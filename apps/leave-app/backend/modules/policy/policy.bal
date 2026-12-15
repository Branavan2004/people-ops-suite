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

# Leave type value for Compassionate Leave.
public const COMPASSIONATE = "compassionate";

# Leave type value for Other Authorized Leave.
public const OTHER_AUTHORIZED = "other_authorized";

# Leave type value for Adoption Leave.
public const ADOPTION = "adoption";

# Leave type value for Shared Parental Leave.
public const SHARED_PARENTAL = "shared_parental";

# Leave type value for Parental Bereavement Leave.
public const PARENTAL_BEREAVEMENT = "parental_bereavement";

# Leave type value for Sick Leave.
public const SICK = "sick";

# Leave type value for Sabbatical Leave.
const SABBATICAL = "sabbatical";

# Employee location for which the France-only rules apply.
public const FRANCE = "France";

# Employee location for which the UK-only rules apply. HRIS also has UK sub-locations such as "UK - TL".
public const UK = "UK";

# Prefix of a UK sub-location in HRIS, such as "UK - TL".
const UK_SUB_LOCATION_PREFIX = "UK - ";

# Maximum length of a Parental Bereavement Leave, in calendar days (two weeks).
public const PARENTAL_BEREAVEMENT_MAX_DAYS = 14;

# Maximum length of a rejection reason, in characters.
public const MAX_REJECTION_REASON_LENGTH = 500;

# Status of a request that is awaiting a decision.
const STATUS_PENDING = "PENDING";

# Status of a request that has been approved.
const STATUS_APPROVED = "APPROVED";

# Check whether an employee may apply for the given leave type at their location.
#
# + leaveType - Leave type value
# + location - Employee location, if known
# + return - An error if the leave type is Compassionate, Other Authorized (France only) or one of the three UK
#            types, and the employee is not in that location. Congés Payés and RTT are not checked here.
public isolated function checkLeaveTypeAllowed(string leaveType, string? location) returns error? {
    if (leaveType == COMPASSIONATE || leaveType == OTHER_AUTHORIZED) && location != FRANCE {
        return error("Compassionate Leave and Other Authorized Leave are only available to employees in France.");
    }
    boolean isUkOnlyType = leaveType == ADOPTION || leaveType == SHARED_PARENTAL || leaveType == PARENTAL_BEREAVEMENT;
    if isUkOnlyType && !isUkLocation(location) {
        return error("Adoption Leave, Shared Parental Leave and Parental Bereavement Leave are only available to " +
            "employees in the UK.");
    }
}

# Check that a leave is not longer than its type allows. Only Parental Bereavement Leave has a limit: two weeks.
# Shared Parental Leave is deliberately not limited, since it can be shared and taken in parts.
#
# + leaveType - Leave type value
# + calendarDays - Number of calendar days from the start date to the end date, both included
# + return - An error if the leave is longer than its type allows
public isolated function checkLeaveLength(string leaveType, int calendarDays) returns error? {
    if leaveType == PARENTAL_BEREAVEMENT && calendarDays > PARENTAL_BEREAVEMENT_MAX_DAYS {
        return error(
            string `Parental Bereavement Leave can be at most 2 weeks (${PARENTAL_BEREAVEMENT_MAX_DAYS} days).`);
    }
}

# Check whether an HRIS work location is in the UK: "UK" or a UK sub-location such as "UK - TL", ignoring surrounding
# spaces.
#
# + location - Employee location, if known
# + return - True if the location is in the UK
isolated function isUkLocation(string? location) returns boolean {
    if location is () {
        return false;
    }
    string trimmed = location.trim();
    return trimmed == UK || trimmed.startsWith(UK_SUB_LOCATION_PREFIX);
}

# Check whether a leave type needs the lead's approval.
#
# + leaveType - Leave type value
# + return - True only for Other Authorized Leave
public isolated function needsLeadApproval(string leaveType) returns boolean {
    return leaveType == OTHER_AUTHORIZED;
}

# Check that a leave request carries the reason its type requires. The lead decides Other Authorized Leave on this
# reason, so it must not be blank.
#
# + leaveType - Leave type value
# + comment - Comment entered by the employee
# + return - An error if the leave type is Other Authorized Leave and the comment is blank
public isolated function checkCommentGiven(string leaveType, string? comment) returns error? {
    if leaveType == OTHER_AUTHORIZED && (comment ?: "").trim().length() == 0 {
        return error("A reason is required for Other Authorized Leave.");
    }
}

# Check whether a leave type requires a sick note at the given location.
#
# + leaveType - Leave type value
# + location - Employee location, if known
# + return - True only for Sick Leave taken by an employee in France
public isolated function requiresSickNote(string leaveType, string? location) returns boolean {
    return leaveType == SICK && location == FRANCE;
}

# Check whether a leave request blocks other leave from overlapping its dates.
#
# + leaveType - Leave type value
# + status - Leave request status
# + return - True for approved requests and for pending requests other than Sabbatical Leave
public isolated function isBlockingLeave(string leaveType, string status) returns boolean {
    if status == STATUS_APPROVED {
        return true;
    }
    return status == STATUS_PENDING && leaveType != SABBATICAL;
}

# Check whether a leave request can still be approved or rejected.
#
# + status - Leave request status
# + return - An error if the request is not pending
public isolated function checkDecidable(string status) returns error? {
    if status != STATUS_PENDING {
        return error("This request is no longer pending.");
    }
}

# Trim and validate a rejection reason.
#
# + reason - Reason supplied by the approver
# + return - The trimmed reason, or an error if it is blank or longer than the maximum length
public isolated function normaliseRejectionReason(string? reason) returns string|error {
    string trimmed = (reason ?: "").trim();
    if trimmed.length() == 0 {
        return error("A reason is required to reject this request.");
    }
    if trimmed.length() > MAX_REJECTION_REASON_LENGTH {
        return error(string `The reason can be at most ${MAX_REJECTION_REASON_LENGTH} characters.`);
    }
    return trimmed;
}

# Maximum number of people a leave can be handed over to.
public const MAX_HANDOVERS = 10;

# Maximum length of a responsibility handover note, in characters.
public const MAX_HANDOVER_NOTE_LENGTH = 200;

# Maximum length of an emergency contact number, in characters.
public const MAX_EMERGENCY_CONTACT_LENGTH = 30;

# Fewest digits an emergency contact number can have.
const MIN_EMERGENCY_CONTACT_DIGITS = 6;

# Most digits an emergency contact number can have (the E.164 maximum).
const MAX_EMERGENCY_CONTACT_DIGITS = 15;

# A person taking over part of the applicant's work during a leave.
public type HandoverEntry record {|
    # Work email of the person taking over
    string email;
    # Short note on the work they take over
    string note;
|};

# Trim and validate the responsibility handover of a leave. At least one person is required, each with a note, and
# the applicant cannot hand over to themselves. Whether each person is an active employee is checked by the caller.
#
# + handovers - Handovers entered by the employee
# + applicantEmail - Email of the leave applicant
# + return - The handovers with emails trimmed and in lowercase and notes trimmed, or an error if they are invalid
public isolated function normaliseHandovers(HandoverEntry[] handovers, string applicantEmail)
    returns HandoverEntry[]|error {

    if handovers.length() == 0 {
        return error("Add at least one person to take over your responsibilities during the leave.");
    }
    if handovers.length() > MAX_HANDOVERS {
        return error(string `You can hand over your responsibilities to at most ${MAX_HANDOVERS} people.`);
    }
    string applicant = applicantEmail.trim().toLowerAscii();
    map<true> added = {};
    HandoverEntry[] normalised = [];
    foreach HandoverEntry handover in handovers {
        string email = handover.email.trim().toLowerAscii();
        string note = handover.note.trim();
        if email.length() == 0 {
            return error("Choose the person taking over each responsibility.");
        }
        if email == applicant {
            return error("You can't hand over your responsibilities to yourself.");
        }
        if added.hasKey(email) {
            return error(string `${email} is added more than once to the responsibility handover.`);
        }
        if note.length() == 0 {
            return error(string `Add a note on the work ${email} will take over.`);
        }
        if note.length() > MAX_HANDOVER_NOTE_LENGTH {
            return error(string `A responsibility handover note can be at most ${MAX_HANDOVER_NOTE_LENGTH} characters.`);
        }
        added[email] = true;
        normalised.push({email, note});
    }
    return normalised;
}

# Trim and validate an emergency contact number. It is optional; when given, it may hold digits, spaces, a leading +,
# hyphens and brackets.
#
# + contact - Emergency contact number entered by the employee
# + return - The trimmed number, nil if none was given, or an error if it is not a valid phone number
public isolated function normaliseEmergencyContact(string? contact) returns string?|error {
    string trimmed = (contact ?: "").trim();
    if trimmed.length() == 0 {
        return ();
    }
    string invalidMessage = "Enter the emergency contact as a phone number, using digits, spaces, a leading +, " +
        "hyphens and brackets.";
    if trimmed.length() > MAX_EMERGENCY_CONTACT_LENGTH || !trimmed.matches(re `^\+?[0-9 \-\(\)]+$`) {
        return error(invalidMessage);
    }
    int digits = re `[0-9]`.findAll(trimmed).length();
    if digits < MIN_EMERGENCY_CONTACT_DIGITS || digits > MAX_EMERGENCY_CONTACT_DIGITS {
        return error(invalidMessage);
    }
    return trimmed;
}

# Someone taking over the applicant's work, as named in the calendar event.
public type EventContact record {|
    # Display name
    string name;
    # Work email
    string email;
|};

final string[] & readonly DAY_NAMES = ["Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat"];
final string[] & readonly MONTH_NAMES = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov",
    "Dec"];

const EVENT_DIVIDER = "───────────────";

# Build the description of the "On Leave" calendar event, as a small card: the dates, who covers while the applicant
# is away and the emergency number. Calendar shows the simple HTML used here (bold, line breaks and links). The notes on
# the work are left out; they go in the leave email. A block with nothing to show is left out.
#
# + startDate - First day of the leave (yyyy-mm-dd)
# + endDate - Last day of the leave (yyyy-mm-dd)
# + contacts - People taking over, in the order given
# + emergencyContact - Emergency contact number, as entered, if any
# + halfDay - "morning" or "afternoon" for a half-day leave, otherwise nil
# + return - Event description as HTML, or an error for a malformed date
public isolated function leaveEventDescription(string startDate, string endDate, EventContact[] contacts,
        string? emergencyContact, string? halfDay = ()) returns string|error {

    string dates = check formatLeaveDates(startDate, endDate);
    string description = string `<b>ON LEAVE</b><br><b>${dates}</b>${halfDay is string ? string ` · ${halfDay}` : ""}`;
    if contacts.length() > 0 {
        description += string `<br>${EVENT_DIVIDER}<br><b>Covering for me</b>`;
        foreach EventContact contact in contacts {
            string email = escapeHtml(contact.email);
            description += string `<br>${escapeHtml(contact.name)}<br><a href="mailto:${email}">${email}</a>`;
        }
    }
    if emergencyContact is string && emergencyContact.trim().length() > 0 {
        string dial = re `[^0-9+]`.replaceAll(emergencyContact, "");
        description += string `<br>${EVENT_DIVIDER}<br><b>Urgent?</b> Call <a href="tel:${dial}">${
            escapeHtml(formatPhoneNumber(emergencyContact))}</a>`;
    }
    return description;
}

# Format a phone number for reading: a 10-digit local number as "077 000 0000", a +94 number as "+94 77 000 0000".
# Anything else is shown as entered.
#
# + number - Phone number, as entered
# + return - The number, spaced for reading
public isolated function formatPhoneNumber(string number) returns string {
    string trimmed = number.trim();
    string digits = re `[^0-9]`.replaceAll(trimmed, "");
    boolean plain = re `[0-9 ()+\-]+`.isFullMatch(trimmed);
    if plain && digits.length() == 10 && digits.startsWith("0") && !trimmed.startsWith("+") {
        return string `${digits.substring(0, 3)} ${digits.substring(3, 6)} ${digits.substring(6)}`;
    }
    if plain && trimmed.startsWith("+94") && digits.length() == 11 {
        return string `+94 ${digits.substring(2, 4)} ${digits.substring(4, 7)} ${digits.substring(7)}`;
    }
    return trimmed;
}

# Escape text for use in HTML.
#
# + text - Text to escape
# + return - The escaped text
isolated function escapeHtml(string text) returns string {
    string escaped = re `&`.replaceAll(text, "&amp;");
    escaped = re `<`.replaceAll(escaped, "&lt;");
    escaped = re `>`.replaceAll(escaped, "&gt;");
    escaped = re `"`.replaceAll(escaped, "&quot;");
    return re `'`.replaceAll(escaped, "&#39;");
}

# Format a leave's dates for reading: "Mon 15 Dec", "Mon 15 – Wed 17 Dec", "Mon 29 Sep – Thu 2 Oct", or with the
# years when the leave crosses into the next year.
#
# + startDate - First day (yyyy-mm-dd)
# + endDate - Last day (yyyy-mm-dd)
# + return - The dates as text, or an error for a malformed date
public isolated function formatLeaveDates(string startDate, string endDate) returns string|error {
    [int, int, int] [startYear, startMonth, startDay] = check parseIsoDate(startDate);
    [int, int, int] [endYear, endMonth, endDay] = check parseIsoDate(endDate);
    string first = string `${dayName(startYear, startMonth, startDay)} ${startDay}`;
    string last = string `${dayName(endYear, endMonth, endDay)} ${endDay} ${MONTH_NAMES[endMonth - 1]}`;

    if startYear == endYear && startMonth == endMonth && startDay == endDay {
        return last;
    }
    if startYear != endYear {
        return string `${first} ${MONTH_NAMES[startMonth - 1]} ${startYear} – ${last} ${endYear}`;
    }
    if startMonth != endMonth {
        return string `${first} ${MONTH_NAMES[startMonth - 1]} – ${last}`;
    }
    return string `${first} – ${last}`;
}

# Split a yyyy-mm-dd date into year, month and day.
#
# + date - Date as yyyy-mm-dd
# + return - [year, month, day], or an error when the date is not in that form
isolated function parseIsoDate(string date) returns [int, int, int]|error {
    string trimmed = date.trim();
    if trimmed.length() != 10 || trimmed[4] != "-" || trimmed[7] != "-" {
        return error(string `Not a yyyy-mm-dd date: ${date}`);
    }
    int year = check int:fromString(trimmed.substring(0, 4));
    int month = check int:fromString(trimmed.substring(5, 7));
    int day = check int:fromString(trimmed.substring(8, 10));
    if month < 1 || month > 12 || day < 1 || day > 31 {
        return error(string `Not a yyyy-mm-dd date: ${date}`);
    }
    return [year, month, day];
}

# The short name of the day of the week for a date (Sakamoto's method).
#
# + year - Year
# + month - Month, 1 to 12
# + day - Day of the month
# + return - "Sun" to "Sat"
isolated function dayName(int year, int month, int day) returns string {
    int[] offsets = [0, 3, 2, 5, 0, 3, 5, 1, 4, 6, 2, 4];
    int y = month < 3 ? year - 1 : year;
    int weekday = (y + y / 4 - y / 100 + y / 400 + offsets[month - 1] + day) % 7;
    return DAY_NAMES[weekday];
}

# Add people to a list of email recipients, once each and ignoring case, keeping the order.
#
# + recipients - The recipients so far
# + extra - People to add
# + return - The recipients followed by those in extra who are not already among them
public isolated function addRecipients(string[] recipients, string[] extra) returns string[] {
    map<true> present = {};
    foreach string recipient in recipients {
        present[recipient.toLowerAscii()] = true;
    }
    string[] all = [...recipients];
    foreach string email in extra {
        string key = email.toLowerAscii();
        if !present.hasKey(key) {
            present[key] = true;
            all.push(email);
        }
    }
    return all;
}
