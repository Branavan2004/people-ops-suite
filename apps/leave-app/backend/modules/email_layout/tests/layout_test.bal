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
function theSubjectBecomesTheHeroTitleWithoutThePrefix() {
    test:assertEquals(heroTitle("[Leave App] Amy will be on leave on 2026-12-15"), "Amy will be on leave on 2026-12-15");
    test:assertEquals(heroTitle("Approval needed"), "Approval needed");
}

@test:Config {}
function theLayoutHoldsTheTitleLabelAndContent() {
    string page = renderEmail("[Leave App] Amy & Co <on leave>", "Leave notification", "<p>Hi All,</p>", 2026);
    test:assertTrue(page.startsWith("<!DOCTYPE html>"));
    test:assertTrue(page.includes("Amy &amp; Co &lt;on leave&gt;"), "the title is escaped");
    test:assertFalse(page.includes("[Leave App]"), "the prefix is dropped");
    test:assertTrue(page.includes(">Leave notification<"));
    test:assertTrue(page.includes("<p>Hi All,</p>"), "the content is kept as given");
    test:assertTrue(page.includes("&copy; 2026 Choreo Labs LLC"));
}

@test:Config {}
function theHandoverPanelListsEachPerson() {
    string html = handoverPanel([
        {name: "Jane", email: "jane@example.com", note: "Payroll <approvals>"},
        {name: "John", email: "john@example.com", note: "  "}
    ]);
    test:assertTrue(html.includes("While I&#39;m out, please reach"));
    test:assertTrue(html.includes("mailto:jane@example.com"));
    test:assertTrue(html.includes("Payroll &lt;approvals&gt;"), "notes are escaped");
    test:assertTrue(html.includes(">John<"));
    test:assertEquals(handoverPanel([]), "", "no panel without people");
}

@test:Config {}
function theEmergencyPanelDialsTheDigits() {
    string html = emergencyPanel(" +44 (20) 7946-0958 ");
    test:assertTrue(html.includes("tel:+442079460958"));
    test:assertTrue(html.includes(">+44 (20) 7946-0958<"));
    test:assertEquals(emergencyPanel(()), "");
    test:assertEquals(emergencyPanel("  "), "");
}

@test:Config {}
function aHeadingReplacesTheSubjectAsTheHeroTitle() {
    string page = renderEmail("[Leave App] Amy will be on leave on Tue, 15 Dec 2026", "Leave notification",
            "<p>Amy has cancelled the leave.</p>", 2026, "Leave cancelled <now>");
    test:assertTrue(page.includes("Leave cancelled &lt;now&gt;"));
    test:assertFalse(page.includes("Amy will be on leave"));
}
