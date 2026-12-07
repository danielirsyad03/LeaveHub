<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.List,java.util.Map,java.math.BigDecimal" %>
<%!
private String myActEsc(Object value) {
    if (value == null) return "";
    return String.valueOf(value).replace("&", "&amp;").replace("<", "&lt;")
            .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
}
private String myActType(Object value) {
    if (value == null) return "Lain-lain";
    switch (String.valueOf(value).toUpperCase(java.util.Locale.ROOT)) {
        case "WORKSHOP": case "BENGKEL": return "Bengkel";
        case "TRAINING": case "LATIHAN": return "Latihan";
        case "SEMINAR": return "Seminar";
        case "CONFERENCE": case "PERSIDANGAN": return "Persidangan";
        case "COURSE": case "KURSUS": return "Kursus";
        default: return "Lain-lain";
    }
}
private String myActDate(Object value) {
    if (value == null) return "—";
    String raw = String.valueOf(value);
    if (raw.matches("\\d{4}-\\d{2}-\\d{2}")) {
        String[] parts = raw.split("-");
        return parts[2] + "/" + parts[1] + "/" + parts[0];
    }
    return raw;
}
%>
<%
@SuppressWarnings("unchecked") List<Map<String,Object>> activities =
        (List<Map<String,Object>>) request.getAttribute("activities");
if (activities == null) activities = java.util.Collections.emptyList();
BigDecimal total = BigDecimal.ZERO;
for (Map<String,Object> activity : activities) {
    if (activity.get("hours") != null) total = total.add((BigDecimal) activity.get("hours"));
}
String contextPath = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Aktiviti Saya - PKB</title>
    <link rel="stylesheet" href="<%=contextPath%>/css/style.css">
    <style>
        .my-activities-page{width:100%;max-width:none;margin:0;padding:0 0 35px;color:#3f4857;font-size:13px}
        .page-header{position:relative;display:flex;align-items:flex-start;justify-content:space-between;gap:25px;margin-bottom:25px;padding-top:0}.page-title{min-width:0;padding-top:0;padding-right:245px}
        .page-title h1{margin:0 0 5px;color:#172033;font-size:28px;font-weight:700;line-height:1.2}.page-title p{margin:6px 0 0;color:#7b8799;font-size:14px}.pkb-attendance-header-actions{position:absolute;top:-2px;right:0;z-index:20}
        .my-activities-summary{display:flex;align-items:center;gap:18px;min-height:82px;padding:14px 18px;margin-bottom:18px;background:#fff;border:1px solid #e5e8ed;border-radius:12px;box-shadow:0 3px 12px rgba(31,41,61,.035)}
        .my-activities-summary-icon{display:flex;align-items:center;justify-content:center;width:42px;height:42px;border-radius:10px;background:#faf0f2;color:#8d1f2d;font-size:20px}
        .my-activities-summary-label{display:block;color:#818b9a;font-size:10px;font-weight:600;letter-spacing:.25px;text-transform:uppercase}
        .my-activities-summary strong{display:block;margin-top:3px;color:#283141;font-size:22px;font-weight:650}
        .my-activities-card{background:#fff;border:1px solid #e5e8ed;border-radius:12px;box-shadow:0 3px 12px rgba(31,41,61,.035);overflow:hidden}
        .my-activities-card-header{padding:16px 20px;border-bottom:1px solid #edf0f3}.my-activities-card-header h2{margin:0;color:#283141;font-size:17px;font-weight:650}
        .my-activities-table-wrap{width:100%;overflow:auto}.my-activities-table{width:100%;min-width:760px;border-collapse:collapse}
        .my-activities-table th,.my-activities-table td{padding:13px 15px;border-bottom:1px solid #edf0f3;text-align:left;vertical-align:top;font-size:12.5px}
        .my-activities-table th{background:#f8f9fb;color:#697487;font-size:11px;font-weight:650;white-space:nowrap}.my-activities-table td{color:#394354}
        .my-activities-table tr:last-child td{border-bottom:0}.my-activity-title{font-weight:650;color:#283141}.my-activity-description{display:block;margin-top:4px;color:#818a99;font-size:11.5px;line-height:1.5}
        .my-activity-type{display:inline-flex;padding:5px 9px;border-radius:20px;background:#f6e9ec;color:#7e1020;font-size:11px;font-weight:600;white-space:nowrap}
        .activity-detail-button{min-height:32px;padding:6px 10px;border:1px solid #8d1f2d;border-radius:7px;background:#8d1f2d;color:#fff;font-size:11.5px;font-weight:600;cursor:pointer}.activity-detail-button:hover{background:#701722;border-color:#701722}
        .activity-detail-row[hidden]{display:none}.activity-detail-row td{padding:14px 18px;background:#fcfcfd}.activity-details-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}.activity-detail-item{padding:10px 12px;border:1px solid #e8ebf0;border-radius:8px;background:#fff}.activity-detail-item span{display:block;margin-bottom:4px;color:#818b9a;font-size:10px;font-weight:600;text-transform:uppercase}.activity-detail-item strong{color:#30394a;font-size:12px;font-weight:600;white-space:pre-wrap}.activity-detail-description{grid-column:1/-1;white-space:pre-wrap;line-height:1.5}
        .my-activity-hours{font-weight:650;color:#283141;white-space:nowrap}.my-activities-empty{text-align:center;padding:36px!important;color:#788294!important}
        @media(max-width:650px){.page-header{position:relative;display:block;min-height:48px;margin:0 0 18px;padding:0}.page-title{width:calc(100% - 106px);max-width:calc(100% - 106px);padding:0}.page-title h1{width:100%;font-size:23px;line-height:1.2}.page-title p{width:100%;margin-top:5px;font-size:12px;line-height:1.4}.pkb-attendance-header-actions{position:absolute;top:0;right:0;width:98px}.pkb-attendance-header-actions .pkb-user-name{display:none!important}}
        @media(max-width:600px){.my-activities-page{padding:0 0 24px}.my-activities-card-header{padding:14px 16px}.my-activities-summary{padding:13px 15px}.page-title h1{font-size:23px}.page-title p{font-size:12px}.activity-details-grid{grid-template-columns:1fr 1fr}.activity-detail-description{grid-column:1/-1}}
    </style>
</head>
<body>
<div class="app">
    <%@ include file="includes/sidebar.jspf" %>
    <main>
        <section class="my-activities-page">
            <header class="page-header">
                <div class="page-title">
                <h1>Aktiviti Saya</h1>
                <p>Senarai bengkel, latihan, seminar dan jumlah jam anda.</p>
                </div>
                <div class="pkb-attendance-header-actions">
                    <%@ include file="includes/header-actions.jspf" %>
                </div>
            </header>
            <div class="my-activities-summary">
                <span class="my-activities-summary-icon" aria-hidden="true">◷</span>
                <div><span class="my-activities-summary-label">Jumlah Jam</span><strong><%=total.stripTrailingZeros().toPlainString()%> jam</strong></div>
            </div>
            <section class="my-activities-card">
                <div class="my-activities-card-header"><h2>Rekod Penyertaan Aktiviti</h2></div>
                <div class="my-activities-table-wrap"><table class="my-activities-table">
                    <thead><tr><th>Nama Aktiviti</th><th>Jenis</th><th>Tarikh</th><th>Tempat</th><th>Penganjur</th><th>Jam</th><th>Butiran</th></tr></thead>
                    <tbody>
                    <% if (activities.isEmpty()) { %>
                    <tr><td colspan="7" class="my-activities-empty">Belum ada rekod aktiviti untuk dipaparkan.</td></tr>
                    <% } else { for (Map<String,Object> activity : activities) { %>
                    <tr>
                        <td><span class="my-activity-title"><%=myActEsc(activity.get("title"))%></span></td>
                        <td><span class="my-activity-type"><%=myActType(activity.get("type"))%></span></td>
                        <td><%=myActDate(activity.get("date"))%></td>
                        <td><%=myActEsc(activity.get("location")).isBlank() ? "—" : myActEsc(activity.get("location"))%></td>
                        <td><%=myActEsc(activity.get("organizer")).isBlank() ? "—" : myActEsc(activity.get("organizer"))%></td>
                        <td class="my-activity-hours"><%=myActEsc(activity.get("hours"))%> jam</td>
                        <td><button type="button" class="activity-detail-button" data-detail="activity-detail-<%=myActEsc(activity.get("id"))%>" aria-expanded="false">Lihat Butiran</button></td>
                    </tr>
                    <tr class="activity-detail-row" id="activity-detail-<%=myActEsc(activity.get("id"))%>" hidden><td colspan="7"><div class="activity-details-grid"><div class="activity-detail-item"><span>Nama aktiviti</span><strong><%=myActEsc(activity.get("title"))%></strong></div><div class="activity-detail-item"><span>Jenis aktiviti</span><strong><%=myActType(activity.get("type"))%></strong></div><div class="activity-detail-item"><span>Tarikh</span><strong><%=myActDate(activity.get("date"))%></strong></div><div class="activity-detail-item"><span>Tempat</span><strong><%=myActEsc(activity.get("location")).isBlank()?"—":myActEsc(activity.get("location"))%></strong></div><div class="activity-detail-item"><span>Penganjur</span><strong><%=myActEsc(activity.get("organizer")).isBlank()?"—":myActEsc(activity.get("organizer"))%></strong></div><div class="activity-detail-item"><span>Jam</span><strong><%=myActEsc(activity.get("hours"))%> jam</strong></div><div class="activity-detail-item activity-detail-description"><span>Penerangan / Catatan</span><strong><%=myActEsc(activity.get("description")).isBlank()?"Tiada penerangan diberikan.":myActEsc(activity.get("description"))%></strong></div></div></td></tr>
                    <% } } %>
                    </tbody>
                </table></div>
            </section>
        </section>
    </main>
</div>
<script>
document.querySelectorAll('.activity-detail-button').forEach(button=>button.addEventListener('click',()=>{const row=document.getElementById(button.dataset.detail);const isOpen=!row.hidden;row.hidden=isOpen;button.setAttribute('aria-expanded',String(!isOpen));button.textContent=isOpen?'Lihat Butiran':'Tutup Butiran';}));
</script>
</body>
</html>
