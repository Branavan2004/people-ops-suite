// Copyright (c) 2026 WSO2 LLC. (https://www.wso2.com).
//
// WSO2 LLC. licenses this file to you under the Apache License,
// Version 2.0 (the "License"); you may not use this file except
// in compliance with the License.
// You may obtain a copy of the License at
//
// http://www.apache.org/licenses/LICENSE-2.0
//
// Unless required by applicable law or agreed to in writing,
// software distributed under the License is distributed on an
// "AS IS" BASIS, WITHOUT WARRANTIES OR CONDITIONS OF ANY
// KIND, either express or implied.  See the License for the
// specific language governing permissions and limitations
// under the License.
import leave_service.database;
import leave_service.email;
import leave_service.employee;
import leave_service.policy;

import ballerina/http;
import ballerina/log;

# Most people whose leave can be looked up at once for the responsibility handover warning.
const MAX_HANDOVER_AVAILABILITY_EMAILS = 20;

# Longest date range the responsibility handover warning checks, in days: one leave application, the longest being a
# year (UK adoption and shared parental leave can run to 52 weeks).
const MAX_HANDOVER_AVAILABILITY_DAYS = 366;

# The responsibility handover and emergency contact number of a leave request, once validated. Neither is saved with
# the leave: they only go into the emails and the calendar event.
type LeaveHandover record {|
    # People taking over the applicant's work, with their names
    email:HandoverDetails[] handovers;
    # Emergency contact number, if given
    string? emergencyContact;
|};

# Validate the responsibility handover and emergency contact number of a leave request, and look up the name of each
# person taking over. Each must be a current employee (active or marked leaver) and not the applicant.
#
# + handovers - Handovers sent with the leave request
# + emergencyContact - Emergency contact number sent with the leave request
# + applicantEmail - Email of the employee the leave is for
# + isRequired - Whether at least one handover is required. Optional for now, so clients that don't send a handover
# yet (such as the Leave App webapp) keep working; a handover that is sent is always validated
# + return - The validated handover, or BadRequest with the reason it is invalid
function resolveLeaveHandover(database:Handover[] handovers, string? emergencyContact, string applicantEmail,
        boolean isRequired = false) returns LeaveHandover|http:BadRequest {

    string?|error contact = policy:normaliseEmergencyContact(emergencyContact);
    if contact is error {
        return handoverBadRequest(contact.message());
    }
    if !isRequired && handovers.length() == 0 {
        return {handovers: [], emergencyContact: contact};
    }
    policy:HandoverEntry[]|error entries = policy:normaliseHandovers(handovers, applicantEmail);
    if entries is error {
        return handoverBadRequest(entries.message());
    }

    email:HandoverDetails[] details = [];
    foreach policy:HandoverEntry entry in entries {
        string notAvailable = string `${entry.email} is not an active employee, so they can't take over your ` +
            "responsibilities.";
        if !entry.email.matches(WSO2_EMAIL_PATTERN) {
            return handoverBadRequest(notAvailable);
        }
        employee:Employee & readonly|error person = employee:getEmployee(entry.email);
        if person is error {
            log:printWarn("Could not look up a person taking over responsibilities", person, handoverEmail = entry.email);
            return handoverBadRequest(notAvailable);
        }
        if !isCurrentEmployee(person.employeeStatus) {
            return handoverBadRequest(notAvailable);
        }
        details.push({name: getEmployeeDisplayName(person), email: entry.email, note: entry.note});
    }
    return {handovers: details, emergencyContact: contact};
}

# Check whether an HR employee status is one the responsibility handover accepts: active or marked leaver.
#
# + status - Employee status from HR
# + return - True if the employee is still employed
isolated function isCurrentEmployee(string? status) returns boolean =>
    status == EMP_STATUS_ACTIVE || status == EMP_STATUS_MARKED_LEAVER;

# Get the emails of the people taking over the applicant's work.
#
# + handover - Validated handover
# + return - Emails of the people taking over
isolated function getHandoverEmails(LeaveHandover handover) returns string[] =>
    from email:HandoverDetails details in handover.handovers
    select details.email;

# Add the people taking over to the recipients of the leave email, once each. They are sent the leave email only: the
# list saved with the leave (and offered again on the next leave) must not include them.
#
# + recipients - Recipients of the leave email, as saved with the leave
# + handover - Validated handover
# + return - The recipients followed by the people taking over who are not already among them
isolated function withHandoverRecipients(string[] recipients, LeaveHandover handover) returns string[] =>
    policy:addRecipients(recipients, getHandoverEmails(handover));

# Get the description of the "On Leave" calendar event: when the applicant is away, who to reach instead and the
# emergency contact number, if given. Falls back to the summary if the dates can't be read.
#
# + summary - Event summary, e.g. "On Leave"
# + startDate - First day of the leave (yyyy-mm-dd)
# + endDate - Last day of the leave (yyyy-mm-dd)
# + handover - Validated handover
# + halfDay - "morning" or "afternoon" for a half-day leave, otherwise nil
# + return - Event description as HTML
isolated function getLeaveEventDescription(string summary, string startDate, string endDate, LeaveHandover handover,
        string? halfDay = ()) returns string {

    policy:EventContact[] contacts = from email:HandoverDetails details in handover.handovers
        select {name: details.name, email: details.email};
    string|error description = policy:leaveEventDescription(startDate, endDate, contacts, handover.emergencyContact,
            halfDay);
    if description is error {
        log:printError("Could not build the calendar event description", description);
        return summary;
    }
    return description;
}

# Find which of the given people are on leave at any time between two dates, for the warning on the leave form. Only
# the emails are returned, not the leave types or dates. Only what the team leave email already shares counts:
# approved leave, other than sabbatical. Pending leave (still waiting on the lead) and sabbaticals are left out, as
# they are hidden from other employees elsewhere.
#
# + emails - Emails of the people taking over
# + startDate - Start date of the leave being applied for (yyyy-mm-dd)
# + endDate - End date of the leave being applied for (yyyy-mm-dd)
# + return - Emails of those with an approved, non-sabbatical leave in the period, in the order given, or an error
function getHandoverPeopleOnLeave(string[] emails, string startDate, string endDate) returns string[]|error {
    if emails.length() == 0 {
        return [];
    }
    string[] emailsOnLeave = check database:getLeaveEmails({
                                                               emails,
                                                               startDate,
                                                               endDate,
                                                               statuses: [database:APPROVED],
                                                               excludedLeaveTypes: [database:SABBATICAL_LEAVE]
                                                           });
    map<true> onLeave = {};
    foreach string email in emailsOnLeave {
        onLeave[email.toLowerAscii()] = true;
    }
    map<true> listed = {};
    string[] result = [];
    foreach string email in emails {
        string key = email.toLowerAscii();
        if onLeave.hasKey(key) && !listed.hasKey(key) {
            listed[key] = true;
            result.push(email);
        }
    }
    return result;
}

# Build a BadRequest response for an invalid responsibility handover.
#
# + message - Reason shown to the employee
# + return - BadRequest response
isolated function handoverBadRequest(string message) returns http:BadRequest => {
    body: {
        message
    }
};
