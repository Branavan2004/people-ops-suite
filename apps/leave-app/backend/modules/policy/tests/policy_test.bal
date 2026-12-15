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

import ballerina/test;

@test:Config {}
function franceOnlyTypesAreRefusedElsewhere() {
    test:assertTrue(checkLeaveTypeAllowed("compassionate", "France") is ());
    test:assertTrue(checkLeaveTypeAllowed("other_authorized", "France") is ());
    test:assertTrue(checkLeaveTypeAllowed("compassionate", "Sri Lanka") is error);
    test:assertTrue(checkLeaveTypeAllowed("other_authorized", ()) is error);
    test:assertTrue(checkLeaveTypeAllowed("casual", "Sri Lanka") is ());
}

@test:Config {}
function ukOnlyTypesAreRefusedElsewhere() {
    foreach string leaveType in ["adoption", "shared_parental", "parental_bereavement"] {
        test:assertTrue(checkLeaveTypeAllowed(leaveType, "UK") is ());
        test:assertTrue(checkLeaveTypeAllowed(leaveType, "UK - TL") is ());
        test:assertTrue(checkLeaveTypeAllowed(leaveType, " UK ") is ());
        test:assertTrue(checkLeaveTypeAllowed(leaveType, "UKraine") is error);
        test:assertTrue(checkLeaveTypeAllowed(leaveType, "Sri Lanka") is error);
        test:assertTrue(checkLeaveTypeAllowed(leaveType, "France") is error);
        test:assertTrue(checkLeaveTypeAllowed(leaveType, ()) is error);
    }
    // UK employees keep the types they already had, and still can't take Compassionate Leave (France only).
    foreach string leaveType in ["casual", "maternity", "paternity", "lieu"] {
        test:assertTrue(checkLeaveTypeAllowed(leaveType, "UK") is ());
    }
    test:assertTrue(checkLeaveTypeAllowed("compassionate", "UK") is error);
}

@test:Config {}
function parentalBereavementIsAtMostTwoWeeks() {
    test:assertTrue(checkLeaveLength("parental_bereavement", 1) is ());
    test:assertTrue(checkLeaveLength("parental_bereavement", 14) is ());
    test:assertTrue(checkLeaveLength("parental_bereavement", 15) is error);
    // Shared Parental Leave and other types have no limit here.
    test:assertTrue(checkLeaveLength("shared_parental", 70) is ());
    test:assertTrue(checkLeaveLength("adoption", 70) is ());
    test:assertTrue(checkLeaveLength("casual", 30) is ());
}

@test:Config {}
function onlyOtherAuthorizedNeedsTheLead() {
    test:assertTrue(needsLeadApproval("other_authorized"));
    test:assertFalse(needsLeadApproval("compassionate"));
    test:assertFalse(needsLeadApproval("sabbatical")); // sabbatical keeps its own flow
}

@test:Config {}
function onlyOtherAuthorizedNeedsAReason() {
    test:assertTrue(checkCommentGiven("other_authorized", ()) is error);
    test:assertTrue(checkCommentGiven("other_authorized", "") is error);
    test:assertTrue(checkCommentGiven("other_authorized", "   ") is error);
    test:assertEquals(checkCommentGiven("other_authorized", "Jury service"), ());
    test:assertEquals(checkCommentGiven("compassionate", ()), ());
    test:assertEquals(checkCommentGiven("sick", ""), ());
}

@test:Config {}
function onlyFranceSickLeaveNeedsANote() {
    test:assertTrue(requiresSickNote("sick", "France"));
    test:assertFalse(requiresSickNote("sick", "Spain"));
    test:assertFalse(requiresSickNote("sick", ()));
    test:assertFalse(requiresSickNote("compassionate", "France"));
}

@test:Config {}
function pendingOtherAuthorizedBlocksOverlapsButPendingSabbaticalDoesNot() {
    test:assertTrue(isBlockingLeave("casual", "APPROVED"));
    test:assertTrue(isBlockingLeave("other_authorized", "PENDING"));
    test:assertFalse(isBlockingLeave("sabbatical", "PENDING"));
    test:assertFalse(isBlockingLeave("other_authorized", "REJECTED"));
    test:assertFalse(isBlockingLeave("casual", "CANCELLED"));
}

@test:Config {}
function onlyPendingRequestsCanBeDecided() {
    test:assertTrue(checkDecidable("PENDING") is ());
    foreach string status in ["APPROVED", "REJECTED", "CANCELLED"] {
        error? result = checkDecidable(status);
        test:assertTrue(result is error);
        test:assertEquals((<error>result).message(), "This request is no longer pending.");
    }
}

@test:Config {}
function rejectionReasonBounds() {
    test:assertTrue(normaliseRejectionReason(()) is error);
    test:assertTrue(normaliseRejectionReason("   ") is error);
    test:assertEquals(normaliseRejectionReason("  Overlaps the release week  "), "Overlaps the release week");
    string fiveHundred = repeatA(500);
    test:assertEquals(normaliseRejectionReason(fiveHundred), fiveHundred);
    string|error tooLong = normaliseRejectionReason(repeatA(501));
    test:assertTrue(tooLong is error);
    test:assertEquals((<error>tooLong).message(), "The reason can be at most 500 characters.");
}

isolated function repeatA(int count) returns string {
    string text = "";
    foreach int _ in 0 ..< count {
        text += "a";
    }
    return text;
}

@test:Config {}
function handoverIsRequired() {
    test:assertEquals((<error>normaliseHandovers([], "jane@example.com")).message(),
            "Add at least one person to take over your responsibilities during the leave.");
}

@test:Config {}
function handoverIsTrimmedAndLowercased() {
    HandoverEntry[]|error handovers = normaliseHandovers([
                {email: " John@EXAMPLE.com ", note: "  Payroll approvals for December "},
                {email: "amy@example.com", note: "Vendor calls"}
            ], "jane@example.com");
    test:assertEquals(handovers, [
                {email: "john@example.com", note: "Payroll approvals for December"},
                {email: "amy@example.com", note: "Vendor calls"}
            ]);
}

@test:Config {}
function handoverToSelfIsRefused() {
    test:assertTrue(normaliseHandovers([{email: "Jane@example.com", note: "Everything"}], "jane@example.com") is error);
}

@test:Config {}
function handoverNeedsAPersonAndANote() {
    test:assertTrue(normaliseHandovers([{email: " ", note: "Payroll"}], "jane@example.com") is error);
    test:assertTrue(normaliseHandovers([{email: "john@example.com", note: "   "}], "jane@example.com") is error);
}

@test:Config {}
function handoverToTheSamePersonTwiceIsRefused() {
    test:assertTrue(normaliseHandovers([
                {email: "john@example.com", note: "Payroll"},
                {email: "JOHN@example.com", note: "Vendor calls"}
            ], "jane@example.com") is error);
}

@test:Config {}
function handoverNoteAndCountAreLimited() {
    string longestNote = "";
    foreach int i in 1 ... MAX_HANDOVER_NOTE_LENGTH {
        longestNote += "a";
    }
    test:assertTrue(normaliseHandovers([{email: "john@example.com", note: longestNote}], "jane@example.com")
            is HandoverEntry[]);
    test:assertTrue(normaliseHandovers([{email: "john@example.com", note: longestNote + "a"}], "jane@example.com")
            is error);

    HandoverEntry[] tooMany = [];
    foreach int i in 0 ... MAX_HANDOVERS {
        tooMany.push({email: string `person${i}@example.com`, note: "Work"});
    }
    test:assertTrue(normaliseHandovers(tooMany.slice(0, MAX_HANDOVERS), "jane@example.com") is HandoverEntry[]);
    test:assertTrue(normaliseHandovers(tooMany, "jane@example.com") is error);
}

@test:Config {}
function emergencyContactIsOptional() {
    test:assertEquals(normaliseEmergencyContact(()), ());
    test:assertEquals(normaliseEmergencyContact("   "), ());
}

@test:Config {}
function emergencyContactAcceptsCommonPhoneFormats() {
    test:assertEquals(normaliseEmergencyContact(" +94 77 000 0000 "), "+94 77 000 0000");
    test:assertEquals(normaliseEmergencyContact("(020) 7946-0958"), "(020) 7946-0958");
    test:assertEquals(normaliseEmergencyContact("0770000000"), "0770000000");
}

@test:Config {}
function emergencyContactRefusesNonPhoneText() {
    test:assertTrue(normaliseEmergencyContact("call my mum") is error);
    test:assertTrue(normaliseEmergencyContact("000 000 0000 ext 2") is error);
    test:assertTrue(normaliseEmergencyContact("00+000000000") is error);
    test:assertTrue(normaliseEmergencyContact("12345") is error);
    test:assertTrue(normaliseEmergencyContact("1234567890123456") is error);
}

@test:Config {}
function leaveDatesReadNaturally() {
    test:assertEquals(formatLeaveDates("2026-12-15", "2026-12-15"), "Tue 15 Dec");
    test:assertEquals(formatLeaveDates("2026-12-14", "2026-12-16"), "Mon 14 – Wed 16 Dec");
    test:assertEquals(formatLeaveDates("2026-09-28", "2026-10-02"), "Mon 28 Sep – Fri 2 Oct");
    test:assertEquals(formatLeaveDates("2026-12-31", "2027-01-04"), "Thu 31 Dec 2026 – Mon 4 Jan 2027");
    test:assertEquals(formatLeaveDates("2028-02-29", "2028-02-29"), "Tue 29 Feb");
    test:assertTrue(formatLeaveDates("15/12/2026", "2026-12-16") is error);
    test:assertTrue(formatLeaveDates("2026-13-01", "2026-12-16") is error);
}

@test:Config {}
function leaveEventDescriptionIsACard() {
    EventContact[] two = [
        {name: "Jane Doe", email: "jane@example.com"},
        {name: "John <Smith>", email: "john@example.com"}
    ];
    test:assertEquals(leaveEventDescription("2026-12-22", "2026-12-24", two, " 0770000000 "),
            "<b>ON LEAVE</b><br><b>Tue 22 – Thu 24 Dec</b>" +
            "<br>───────────────<br><b>Covering for me</b>" +
            "<br>Jane Doe<br><a href=\"mailto:jane@example.com\">jane@example.com</a>" +
            "<br>John &lt;Smith&gt;<br><a href=\"mailto:john@example.com\">john@example.com</a>" +
            "<br>───────────────<br><b>Urgent?</b> Call <a href=\"tel:0770000000\">077 000 0000</a>");
}

@test:Config {}
function leaveEventDescriptionLeavesOutWhatIsMissing() {
    test:assertEquals(leaveEventDescription("2026-12-15", "2026-12-15", [], ()), "<b>ON LEAVE</b><br><b>Tue 15 Dec</b>");
    test:assertEquals(leaveEventDescription("2026-12-15", "2026-12-15", [], "  "), "<b>ON LEAVE</b><br><b>Tue 15 Dec</b>");
    test:assertEquals(leaveEventDescription("2026-12-15", "2026-12-15", [{name: "Amy", email: "amy@example.com"}], (),
            "morning"),
            "<b>ON LEAVE</b><br><b>Tue 15 Dec</b> · morning<br>───────────────<br><b>Covering for me</b>" +
            "<br>Amy<br><a href=\"mailto:amy@example.com\">amy@example.com</a>");
    test:assertTrue(leaveEventDescription("bad", "2026-12-15", [], ()) is error);
}

@test:Config {}
function phoneNumbersAreSpacedForReading() {
    test:assertEquals(formatPhoneNumber("0770000000"), "077 000 0000");
    test:assertEquals(formatPhoneNumber(" 077-000-0000 "), "077 000 0000");
    test:assertEquals(formatPhoneNumber("+94770000000"), "+94 77 000 0000");
    test:assertEquals(formatPhoneNumber("+44 20 7946 0958"), "+44 20 7946 0958");
    test:assertEquals(formatPhoneNumber("070 000 000"), "070 000 000");
    test:assertEquals(formatPhoneNumber("ext. 4455"), "ext. 4455");
}

@test:Config {}
function recipientsAreAddedOnceEach() {
    test:assertEquals(addRecipients(["lead@example.com", "team@example.com"],
            ["john@example.com", "LEAD@example.com", "john@example.com"]),
            ["lead@example.com", "team@example.com", "john@example.com"]);
    test:assertEquals(addRecipients([], []), []);
}
