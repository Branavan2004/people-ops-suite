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

// The Leave App email layout: the Choreo Labs logo, a dark hero with a label and a title, a white body card and a
// light footer, with dark-mode and mobile styles. Kept apart from the email module, which holds configuration and the
// email client, so the HTML can be built and tested on its own.

const FONT = "'Sora',system-ui,-apple-system,'Segoe UI',Arial,sans-serif";
const HERO_BG = "#050A1C";
const SUBJECT_PREFIX = "[Leave App] ";

# Someone taking over the applicant's work, as shown in the email.
public type HandoverPerson record {|
    # Display name
    string name;
    # Work email
    string email;
    # Short note on the work they take over
    string note;
|};

# Escape text for use in HTML.
#
# + text - Text to escape
# + return - The escaped text
public isolated function escapeHtml(string text) returns string {
    string escaped = re `&`.replaceAll(text, "&amp;");
    escaped = re `<`.replaceAll(escaped, "&lt;");
    escaped = re `>`.replaceAll(escaped, "&gt;");
    escaped = re `"`.replaceAll(escaped, "&quot;");
    return re `'`.replaceAll(escaped, "&#39;");
}

# The hero title for a subject: the subject without the "[Leave App] " prefix.
#
# + subject - Email subject
# + return - The title text
public isolated function heroTitle(string subject) returns string =>
    subject.startsWith(SUBJECT_PREFIX) ? subject.substring(SUBJECT_PREFIX.length()) : subject;

# Put an email's content into the Leave App layout.
#
# + subject - Email subject, shown as the hero title (without the "[Leave App] " prefix) and as the page title
# + eyebrow - Short label above the title, e.g. "Leave notification"
# + content - The email's content, as HTML. Inserted as given, so it must already be safe HTML
# + year - Year for the copyright line
# + heading - Hero title to show in place of the subject, e.g. when the subject is kept from an earlier email
# + return - The complete HTML document
public isolated function renderEmail(string subject, string eyebrow, string content, int year, string? heading = ())
    returns string {
    string title = escapeHtml(heading ?: heroTitle(subject));
    string label = escapeHtml(eyebrow);
    return string `<!DOCTYPE html>
<html lang="en" dir="ltr" xmlns="http://www.w3.org/1999/xhtml" xmlns:v="urn:schemas-microsoft-com:vml" xmlns:o="urn:schemas-microsoft-com:office:office">
<head>
<meta charset="utf-8">
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<meta http-equiv="X-UA-Compatible" content="IE=edge">
<meta name="x-apple-disable-message-reformatting">
<meta name="format-detection" content="telephone=no, date=no, address=no, email=no, url=no">
<meta name="color-scheme" content="light dark">
<meta name="supported-color-schemes" content="light dark">
<title>${title}</title>
<!--[if !mso]><!-->
<link href="https://fonts.googleapis.com/css2?family=Sora:wght@400;600&display=swap" rel="stylesheet" type="text/css">
<style type="text/css">@import url('https://fonts.googleapis.com/css2?family=Sora:wght@400;600&display=swap');</style>
<!--<![endif]-->
<!--[if mso]>
<noscript><xml><o:OfficeDocumentSettings><o:AllowPNG/><o:PixelsPerInch>96</o:PixelsPerInch></o:OfficeDocumentSettings></xml></noscript>
<style type="text/css">
  body, table, td, div, p, a, span, h1, li { font-family: 'Segoe UI', Arial, sans-serif !important; mso-line-height-rule: exactly; }
  a { text-decoration: none; }
</style>
<![endif]-->
<style type="text/css">
  html, body { margin: 0 !important; padding: 0 !important; height: 100% !important; width: 100% !important; }
  * { -ms-text-size-adjust: 100%; -webkit-text-size-adjust: 100%; }
  table, td { mso-table-lspace: 0pt !important; mso-table-rspace: 0pt !important; border-collapse: collapse; }
  img { -ms-interpolation-mode: bicubic; border: 0; outline: none; text-decoration: none; display: block; }
  a { text-decoration: none; }
  a[x-apple-data-detectors], .unstyle-auto-detected-links a {
    color: inherit !important; text-decoration: none !important; font-size: inherit !important;
    font-family: inherit !important; font-weight: inherit !important; line-height: inherit !important;
  }
  .content p, .content li { margin: 0 0 14px; font-family: ${FONT}; font-size: 16px; line-height: 27px; color: #3F465C; }
  .content ul { margin: 0 0 14px; padding-left: 22px; }

  @media only screen and (max-width: 620px) {
    .outer-pad { padding-left: 10px !important; padding-right: 10px !important; }
    .px        { padding-left: 24px !important; padding-right: 24px !important; }
    .pt-hero   { padding-top: 40px !important; }
    .pb-hero   { padding-bottom: 40px !important; }
    .h1        { font-size: 24px !important; line-height: 30px !important; letter-spacing: -0.4px !important; }
  }

  @media (prefers-color-scheme: dark) {
    .dm-page  { background-color: #000000 !important; background-image: none !important; }
    .logo-light { display: none !important; }
    .logo-dark  { display: block !important; max-height: none !important; overflow: visible !important; }
    .dm-card  { background-color: #262626 !important; }
    .dm-panel { background-color: #1A1A1A !important; border-color: #333333 !important; }
    .dm-divider { border-color: #333333 !important; }
    .dm-foot  { background-color: #1A1A1A !important; background-image: none !important; border-color: #333333 !important; }
    .dm-head  { color: #FFFFFF !important; }
    .dm-text, .content p, .content li { color: #C9CDD6 !important; }
    .dm-muted { color: #8D93A5 !important; }
    .dm-link  { color: #FFFFFF !important; }
  }
  [data-ogsc] .dm-head  { color: #FFFFFF !important; }
  [data-ogsc] .dm-text, [data-ogsc] .content p, [data-ogsc] .content li { color: #C9CDD6 !important; }
  [data-ogsc] .dm-muted { color: #8D93A5 !important; }
  [data-ogsc] .dm-link  { color: #FFFFFF !important; }
  [data-ogsb] .dm-page  { background-color: #000000 !important; background-image: none !important; }
  [data-ogsc] .logo-light { display: none !important; }
  [data-ogsc] .logo-dark  { display: block !important; max-height: none !important; overflow: visible !important; }
  [data-ogsb] .dm-card  { background-color: #262626 !important; }
  [data-ogsb] .dm-panel { background-color: #1A1A1A !important; }
  [data-ogsb] .dm-foot  { background-color: #1A1A1A !important; }

  u + .body .gm-screen, u + #body .gm-screen         { background: #000000; mix-blend-mode: screen; }
  u + .body .gm-difference, u + #body .gm-difference { background: #000000; mix-blend-mode: difference; }
</style>
</head>
<body id="body" class="body dm-page" style="margin:0; padding:0; width:100%; word-spacing:normal; background-color:#EEF0F3; -webkit-font-smoothing:antialiased;">
<div role="article" aria-roledescription="email" aria-label="${title}" lang="en" dir="ltr" style="font-size:16px;">
  <table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" class="dm-page" bgcolor="#EEF0F3" style="width:100%; background-color:#EEF0F3; background-image:linear-gradient(#EEF0F3,#EEF0F3);">
    <tr>
      <td align="center" valign="top" class="outer-pad" style="padding:0 16px;">
        <!--[if mso]><table role="presentation" width="640" align="center" border="0" cellpadding="0" cellspacing="0"><tr><td><![endif]-->
        <table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" style="width:100%; max-width:640px; margin:0 auto;">
          <tr>
            <td style="padding:16px 6px 16px 0;">
              <img class="logo-light" src="https://choreolabs.com/themes/wso2theme/images/choreo/email/choreo-labs-logo-chip-grey.png" width="170" height="38" alt="Choreo Labs" style="display:block; width:170px; max-width:170px; height:auto; border:0; color:#050A1C; font-family:Arial,sans-serif; font-size:18px; line-height:22px; font-weight:bold;"><!--[if !mso]><!--><div class="logo-dark" style="display:none; max-height:0; overflow:hidden; mso-hide:all; padding:8px;"><img src="https://choreolabs.com/themes/wso2theme/images/choreo/email/choreo-labs-white.png" width="154" height="22" alt="Choreo Labs" style="display:block; width:154px; max-width:154px; height:auto; border:0; color:#FFFFFF; font-family:Arial,sans-serif; font-size:18px; line-height:22px; font-weight:bold;"></div><!--<![endif]-->
            </td>
          </tr>
          <tr>
            <td class="px pt-hero pb-hero" align="left" bgcolor="${HERO_BG}" style="background-color:${HERO_BG}; background-image:linear-gradient(${HERO_BG},${HERO_BG}); border-radius:16px 16px 0 0; padding:48px 7.5% 48px; mso-padding-alt:48px 48px 48px 48px;">
              <p style="margin:0 0 12px; font-family:${FONT}; font-size:13px; line-height:20px; font-weight:600; letter-spacing:1.5px; text-transform:uppercase; color:#AEB6C6; mso-line-height-rule:exactly;"><span class="gm-screen"><span class="gm-difference" style="color:#AEB6C6;">${label}</span></span></p>
              <h1 class="h1" style="margin:0; font-family:${FONT}; font-size:28px; line-height:36px; font-weight:600; letter-spacing:-0.6px; color:#FFFFFF; word-wrap:break-word; overflow-wrap:break-word; mso-line-height-rule:exactly;"><span class="gm-screen"><span class="gm-difference" style="color:#FFFFFF;">${title}</span></span></h1>
            </td>
          </tr>
          <tr>
            <td class="dm-card px content" bgcolor="#FFFFFF" style="background-color:#FFFFFF; padding:40px 7.5% 32px; mso-padding-alt:40px 48px 32px 48px; font-family:${FONT}; font-size:16px; line-height:27px; color:#3F465C;">
${content}
            </td>
          </tr>
          <tr>
            <td bgcolor="#F4F6FA" class="px dm-foot" style="background-color:#F4F6FA; border-top:1px solid #E6E8ED; border-radius:0 0 16px 16px; padding:24px 7.5% 24px; mso-padding-alt:24px 48px 24px 48px;">
              <p class="dm-muted" style="margin:0 0 6px; font-family:${FONT}; font-size:12px; line-height:19px; color:#5B6275;">This is a system-generated email from the Leave App. Please don't reply to it.</p>
              <p class="dm-muted" style="margin:0; font-family:${FONT}; font-size:12px; line-height:19px; color:#5B6275;">&copy; ${year} Choreo Labs LLC. All Rights Reserved.</p>
            </td>
          </tr>
          <tr><td height="32" style="height:32px; font-size:0; line-height:0;">&nbsp;</td></tr>
        </table>
        <!--[if mso]></td></tr></table><![endif]-->
      </td>
    </tr>
  </table>
</div>
</body>
</html>`;
}

# A small uppercase label at the top of a panel.
#
# + text - Label text
# + return - HTML
isolated function panelLabel(string text) returns string =>
    string `<p class="dm-muted" style="margin:0 0 10px; font-family:${FONT}; font-size:12px; line-height:18px; font-weight:600; letter-spacing:1px; text-transform:uppercase; color:#5B6275;">${escapeHtml(text)}</p>`;

# A light rounded panel around some content.
#
# + inner - Panel content, as HTML
# + return - HTML
isolated function panel(string inner) returns string =>
    string `<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0" style="margin:8px 0 18px;"><tr><td class="dm-panel" bgcolor="#F4F6FA" style="background-color:#F4F6FA; border:1px solid #E6E8ED; border-radius:12px; padding:18px 22px;">${inner}</td></tr></table>`;

# The panel listing who takes over the applicant's work: each person's name, email (as a link) and note.
#
# + people - People taking over, in the order given
# + heading - Panel heading
# + return - HTML, or an empty string when there is nobody
public isolated function handoverPanel(HandoverPerson[] people, string heading = "While I'm out, please reach")
        returns string {
    if people.length() == 0 {
        return "";
    }
    string rows = "";
    foreach int i in 0 ..< people.length() {
        HandoverPerson person = people[i];
        string email = escapeHtml(person.email);
        string divider = i == 0 ? "" : "border-top:1px solid #E6E8ED; ";
        string padTop = i == 0 ? "0" : "14px";
        string padBottom = i == people.length() - 1 ? "0" : "14px";
        string note = person.note.trim().length() == 0 ? "" :
            string `<p class="dm-text" style="margin:4px 0 0; font-family:${FONT}; font-size:14px; line-height:22px; color:#3F465C;">${escapeHtml(person.note)}</p>`;
        rows += string `<tr><td class="${i == 0 ? "" : "dm-divider"}" style="${divider}padding:${padTop} 0 ${padBottom};"><p class="dm-head" style="margin:0; font-family:${FONT}; font-size:15px; line-height:22px; font-weight:600; color:#050A1C;">${escapeHtml(person.name)}</p><p style="margin:2px 0 0; font-family:${FONT}; font-size:14px; line-height:20px;"><a href="mailto:${email}" class="dm-link" style="color:#D2461B; text-decoration:none;">${email}</a></p>${note}</td></tr>`;
    }
    return panel(panelLabel(heading) +
        string `<table role="presentation" width="100%" border="0" cellpadding="0" cellspacing="0">${rows}</table>`);
}

# The panel with the emergency contact number, as a tap-to-call link.
#
# + number - Emergency contact number, as entered
# + return - HTML, or an empty string when there is no number
public isolated function emergencyPanel(string? number) returns string {
    if number is () || number.trim().length() == 0 {
        return "";
    }
    string shown = escapeHtml(number.trim());
    string dial = re `[^0-9+]`.replaceAll(number, "");
    return panel(panelLabel("In an emergency") +
        string `<p style="margin:0; font-family:${FONT}; font-size:16px; line-height:24px; font-weight:600;"><a href="tel:${dial}" class="dm-link" style="color:#050A1C; text-decoration:none;">${shown}</a></p>`);
}
