<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.List,java.util.Map" %>
<%!
private String actAdminEsc(Object v) {
    if (v == null) return "";
    return String.valueOf(v).replace("&", "&amp;").replace("<", "&lt;")
            .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
}
private String actAdminType(Object value) {
    if (value == null) return "Lain-lain";
    String type = String.valueOf(value);
    switch (type.toUpperCase(java.util.Locale.ROOT)) {
        case "WORKSHOP": case "BENGKEL": return "Bengkel";
        case "TRAINING": case "LATIHAN": return "Latihan";
        case "SEMINAR": return "Seminar";
        case "CONFERENCE": case "PERSIDANGAN": return "Persidangan";
        case "COURSE": case "KURSUS": return "Kursus";
        default: return "Lain-lain";
    }
}
private String actAdminDate(Object value) {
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
if (!"HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole")))) {
    response.sendError(403);
    return;
}
@SuppressWarnings("unchecked") List<Map<String,Object>> staff =
        (List<Map<String,Object>>) request.getAttribute("staff");
@SuppressWarnings("unchecked") List<Map<String,Object>> activities =
        (List<Map<String,Object>>) request.getAttribute("activities");
@SuppressWarnings("unchecked") List<Integer> selected =
        (List<Integer>) request.getAttribute("selectedStaffIds");
Map<String,Object> edit = (Map<String,Object>) request.getAttribute("editActivity");
if (staff == null) staff = java.util.Collections.emptyList();
if (activities == null) activities = java.util.Collections.emptyList();
String message = session.getAttribute("activityMessage") == null ? "" : String.valueOf(session.getAttribute("activityMessage"));
session.removeAttribute("activityMessage");
String error = session.getAttribute("activityError") == null ? "" : String.valueOf(session.getAttribute("activityError"));
session.removeAttribute("activityError");
String contextPath = request.getContextPath();
String filterSearch = request.getAttribute("filterSearch") == null ? "" : String.valueOf(request.getAttribute("filterSearch"));
String filterType = request.getAttribute("filterType") == null ? "" : String.valueOf(request.getAttribute("filterType"));
String filterStaff = request.getAttribute("filterStaff") == null ? "" : String.valueOf(request.getAttribute("filterStaff"));
String filterDateFrom = request.getAttribute("filterDateFrom") == null ? "" : String.valueOf(request.getAttribute("filterDateFrom"));
String filterDateTo = request.getAttribute("filterDateTo") == null ? "" : String.valueOf(request.getAttribute("filterDateTo"));
%>
<!DOCTYPE html>
<html lang="ms">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>Pengurusan Aktiviti Staf - PKB</title>
    <link rel="stylesheet" href="<%=contextPath%>/css/style.css">
    <style>
        .staff-activities-page{width:100%;max-width:none;margin:0;padding:0 0 35px;color:#3f4857;font-size:13px}
        .staff-activities-page button,.staff-activities-page input,.staff-activities-page select,.staff-activities-page textarea{font:inherit;box-sizing:border-box}
        .page-header{position:relative;display:flex;align-items:flex-start;justify-content:space-between;gap:25px;margin-bottom:25px;padding-top:0}
        .page-title{min-width:0;padding-top:0;padding-right:245px}
        .page-title h1{margin:0 0 5px;color:#172033;font-size:28px;font-weight:700;line-height:1.2}
        .page-title p{margin:6px 0 0;color:#7b8799;font-size:14px}
        .pkb-attendance-header-actions{position:absolute;top:-2px;right:0;z-index:20}
        .activity-message{padding:11px 14px;margin-bottom:16px;border-radius:8px;font-size:12.5px;font-weight:500}
        .activity-message.success{background:#eef8f2;border:1px solid #cfe7d8;color:#256847}
        .activity-message.error{background:#fff1f2;border:1px solid #efced3;color:#9f2f3a}
        .activity-card{margin-bottom:18px;background:#fff;border:1px solid #e5e8ed;border-radius:12px;box-shadow:0 3px 12px rgba(31,41,61,.035);overflow:hidden}
        .activity-card-header{display:flex;align-items:center;justify-content:space-between;gap:12px;padding:16px 20px;border-bottom:1px solid #edf0f3}
        .activity-card-header h2{margin:0;color:#283141;font-size:17px;line-height:1.35;font-weight:650}
        .activity-card-body{padding:20px}
        .activity-form-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:14px}
        .activity-field{display:flex;min-width:0;flex-direction:column;gap:6px}
        .activity-field.wide{grid-column:1/-1}
        .activity-field label,.activity-field .field-label{font-size:12px;font-weight:600;color:#697487}
        .activity-field input:not([type=checkbox]),.activity-field select,.activity-field textarea,.activity-search{width:100%;min-height:42px;padding:10px 12px;color:#30394a;background:#fff;border:1px solid #dce1e8;border-radius:7px;outline:none}
        .activity-field textarea{min-height:76px;resize:vertical}
        .activity-field input:focus,.activity-field select:focus,.activity-field textarea:focus,.activity-search:focus{border-color:#8d1f2d;box-shadow:0 0 0 3px rgba(141,31,45,.1)}
        .activity-search::placeholder,.activity-field input::placeholder,.activity-field textarea::placeholder{color:#98a1b0}
        .staff-selection-tools{display:flex;align-items:center;justify-content:space-between;gap:12px;margin:10px 0}
        .staff-selection-count{color:#788294;font-size:12px}
        .staff-selection-list{max-height:250px;margin-top:8px;overflow:auto;border:1px solid #e1e5eb;border-radius:8px}
        .staff-selection-empty{padding:18px;color:#788294;text-align:center;font-size:12px}
        .staff-selection-row{display:flex;align-items:center;gap:10px;padding:10px 12px;border-bottom:1px solid #eef0f3;color:#394354;font-size:13px;cursor:pointer}
        .staff-selection-row[hidden]{display:none}
        .staff-selection-row:last-child{border-bottom:0}
        .staff-selection-row:hover{background:#fafbfc}
        .staff-selection-row input{width:16px;height:16px;min-height:16px;flex:0 0 16px;accent-color:#8d1f2d}
        .staff-selection-row small{display:block;margin-top:2px;color:#818a99;font-size:11.5px}
        .activity-actions{display:flex;flex-wrap:wrap;gap:9px;margin-top:17px}
        .activity-button{display:inline-flex;align-items:center;justify-content:center;min-height:38px;padding:9px 15px;border:1px solid transparent;border-radius:7px;text-decoration:none;font-size:12.5px;font-weight:600;cursor:pointer}
        .activity-button.primary{background:#8d1f2d;color:#fff}.activity-button.primary:hover{background:#701722}
        .activity-button.secondary{background:#f2f4f7;border-color:#e4e7ec;color:#465062}
        .activity-button.danger{background:#fff0f2;border-color:#f2d8dc;color:#a2303b}
        #activitySearch{max-width:480px;margin:16px 20px 12px}.activity-field .activity-search{max-width:none;margin:0}
        .activity-table-wrap{width:100%;overflow:auto}
        .activity-table{width:100%;min-width:850px;border-collapse:collapse}
        .activity-table th,.activity-table td{padding:12px 14px;border-bottom:1px solid #edf0f3;text-align:left;vertical-align:middle;font-size:12.5px}
        .activity-table th{background:#f8f9fb;color:#697487;font-size:11px;font-weight:650;white-space:nowrap}
        .activity-table td{color:#394354}.activity-table tr:last-child td{border-bottom:0}
        .activity-type-pill{display:inline-flex;padding:5px 9px;border-radius:20px;background:#f6e9ec;color:#7e1020;font-size:11px;font-weight:600;white-space:nowrap}
        .activity-secondary-text{display:block;margin-top:3px;color:#818a99;font-size:11.5px}
        .activity-detail-button{min-height:34px;padding:7px 11px;border:1px solid #8d1f2d;border-radius:7px;background:#8d1f2d;color:#fff;font-size:11.5px;font-weight:600;cursor:pointer}.activity-detail-button:hover{background:#701722;border-color:#701722}
        .activity-detail-row[hidden]{display:none}.activity-detail-row td{padding:14px 18px;background:#fcfcfd}.activity-details-grid{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}.activity-detail-item{padding:10px 12px;border:1px solid #e8ebf0;border-radius:8px;background:#fff}.activity-detail-item span{display:block;margin-bottom:4px;color:#818b9a;font-size:10px;font-weight:600;text-transform:uppercase}.activity-detail-item strong{color:#30394a;font-size:12px;font-weight:600;white-space:pre-wrap}.activity-detail-description{grid-column:1/-1;white-space:pre-wrap;line-height:1.5}
        .activity-table-actions{display:flex;align-items:center;gap:9px;white-space:nowrap}
        .activity-table-actions form{margin:0}.activity-edit-link{color:#8d1f2d;font-weight:600;text-decoration:none}
        .activity-empty{text-align:center;padding:30px!important;color:#788294!important}
        @media(max-width:900px){.activity-form-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
        @media(max-width:650px){.page-header{position:relative;display:block;min-height:48px;margin:0 0 18px;padding:0}.page-title{width:calc(100% - 106px);max-width:calc(100% - 106px);padding:0}.page-title h1{width:100%;font-size:23px;line-height:1.2}.page-title p{width:100%;margin-top:5px;font-size:12px;line-height:1.4}.pkb-attendance-header-actions{position:absolute;top:0;right:0;width:98px}.pkb-attendance-header-actions .pkb-user-name{display:none!important}}
        @media(max-width:600px){.staff-activities-page{padding:0 0 24px}.activity-card-body{padding:15px}.activity-form-grid{grid-template-columns:1fr}.activity-field.wide{grid-column:auto}.page-title h1{font-size:23px}.page-title p{font-size:12px}}
    </style>
</head>
<body>
<div class="app">
    <%@ include file="includes/sidebar.jspf" %>
    <main>
        <section class="staff-activities-page">
            <header class="page-header">
                <div class="page-title"><h1>Pengurusan Aktiviti Staf</h1>
                <p>Rekod aktiviti sekali dan pilih semua pekerja yang menyertainya.</p></div>
                <div class="pkb-attendance-header-actions">
                    <%@ include file="includes/header-actions.jspf" %>
                </div>
            </header>
            <% if (!message.isBlank()) { %><div class="activity-message success"><%=actAdminEsc(message)%></div><% } %>
            <% if (!error.isBlank()) { %><div class="activity-message error"><%=actAdminEsc(error)%></div><% } %>

            <section class="activity-card">
                <div class="activity-card-header"><h2><%=edit == null ? "Tambah Aktiviti" : "Kemas Kini Aktiviti"%></h2></div>
                <div class="activity-card-body">
                    <form method="post" action="<%=contextPath%>/staff-activities">
                        <input type="hidden" name="action" value="save">
                        <% if (edit != null) { %><input type="hidden" name="id" value="<%=actAdminEsc(edit.get("id"))%>"><% } %>
                        <div class="activity-form-grid">
                            <div class="activity-field"><label for="title">Nama aktiviti *</label><input id="title" name="title" required maxlength="200" value="<%=edit == null ? "" : actAdminEsc(edit.get("title"))%>" placeholder="Contoh: Bengkel Khidmat Pelanggan"></div>
                            <div class="activity-field"><label for="type">Jenis aktiviti *</label><select id="type" name="type" required><% String curType = edit == null ? "" : String.valueOf(edit.get("type")); String[][] types = {{"Workshop","Bengkel"},{"Training","Latihan"},{"Seminar","Seminar"},{"Conference","Persidangan"},{"Course","Kursus"},{"Other","Lain-lain"}}; for (String[] t : types) { %><option value="<%=t[0]%>" <%=t[0].equalsIgnoreCase(curType) || t[1].equalsIgnoreCase(curType) ? "selected" : ""%>><%=t[1]%></option><% } %></select></div>
                            <div class="activity-field"><label for="activityDate">Tarikh aktiviti *</label><input id="activityDate" type="date" name="activityDate" required value="<%=edit == null ? "" : actAdminEsc(edit.get("date"))%>"></div>
                            <div class="activity-field"><label for="location">Tempat</label><input id="location" name="location" maxlength="200" value="<%=edit == null ? "" : actAdminEsc(edit.get("location"))%>" placeholder="Lokasi atau dalam talian"></div>
                            <div class="activity-field"><label for="organizer">Penganjur</label><input id="organizer" name="organizer" maxlength="160" value="<%=edit == null ? "" : actAdminEsc(edit.get("organizer"))%>"></div>
                            <div class="activity-field"><label for="hours">Jam bagi setiap pekerja</label><input id="hours" type="number" name="hours" min="0" max="999.99" step="0.01" placeholder="Contoh: 1" value="<%=edit == null || edit.get("hours") == null ? "" : actAdminEsc(edit.get("hours"))%>"></div>
                            <div class="activity-field wide"><label for="description">Penerangan atau catatan</label><textarea id="description" name="description" maxlength="2000"><%=edit == null ? "" : actAdminEsc(edit.get("description"))%></textarea></div>
                            <div class="activity-field wide">
                                <span class="field-label">Pilih pekerja yang menyertai *</span>
                                <input class="activity-search" id="staffSearch" type="search" placeholder="Cari nama, e-mel atau jabatan">
                                <div class="staff-selection-tools"><span class="staff-selection-count" id="selectedCount">0 pekerja dipilih</span><button class="activity-button secondary" type="button" id="toggleVisible">Pilih yang dipaparkan</button></div>
                                <div class="staff-selection-list" id="staffList">
                                    <% if (staff.isEmpty()) { %><div class="staff-selection-empty">Tiada akaun pekerja aktif ditemui.</div><% } else { for (Map<String,Object> person : staff) { int personId = ((Number)person.get("id")).intValue(); boolean checked = selected != null && selected.contains(personId); String searchText = String.valueOf(person.get("name")) + " " + person.get("email") + " " + person.get("department"); %>
                                    <label class="staff-selection-row" data-search="<%=actAdminEsc(searchText).toLowerCase(java.util.Locale.ROOT)%>"><input type="checkbox" name="staffIds" value="<%=personId%>" <%=checked ? "checked" : ""%>><span><%=actAdminEsc(person.get("name"))%><small><%=actAdminEsc(person.get("department"))%><%=person.get("email") == null ? "" : " · " + actAdminEsc(person.get("email"))%></small></span></label>
                                    <% } } %>
                                </div>
                            </div>
                        </div>
                        <div class="activity-actions"><button class="activity-button primary" type="submit"><%=edit == null ? "Simpan Aktiviti" : "Simpan Perubahan"%></button><% if (edit != null) { %><a class="activity-button secondary" href="<%=contextPath%>/staff-activities">Batal</a><% } %></div>
                    </form>
                </div>
            </section>

            <section class="activity-card">
                <div class="activity-card-header"><h2>Tapis Senarai dan Cetak</h2></div>
                <div class="activity-card-body">
                    <form method="get" action="<%=contextPath%>/staff-activities">
                        <div class="activity-form-grid">
                            <div class="activity-field"><label for="filterSearch">Carian</label><input id="filterSearch" name="q" value="<%=actAdminEsc(filterSearch)%>" placeholder="Nama aktiviti atau peserta"></div>
                            <div class="activity-field"><label for="filterType">Jenis aktiviti</label><select id="filterType" name="filterType"><option value="">Semua jenis</option><% String[][] filterTypes = {{"Workshop","Bengkel"},{"Training","Latihan"},{"Seminar","Seminar"},{"Conference","Persidangan"},{"Course","Kursus"},{"Other","Lain-lain"}}; for (String[] t : filterTypes) { %><option value="<%=t[0]%>" <%=t[0].equals(filterType) ? "selected" : ""%>><%=t[1]%></option><% } %></select></div>
                            <div class="activity-field"><label for="filterStaff">Nama pekerja</label><select id="filterStaff" name="filterStaff"><option value="">Semua pekerja</option><% for (Map<String,Object> person : staff) { String personId = String.valueOf(person.get("id")); %><option value="<%=personId%>" <%=personId.equals(filterStaff) ? "selected" : ""%>><%=actAdminEsc(person.get("name"))%></option><% } %></select></div>
                            <div class="activity-field"><label for="filterDateFrom">Tarikh dari</label><input id="filterDateFrom" type="date" name="dateFrom" value="<%=actAdminEsc(filterDateFrom)%>"></div>
                            <div class="activity-field"><label for="filterDateTo">Tarikh hingga</label><input id="filterDateTo" type="date" name="dateTo" value="<%=actAdminEsc(filterDateTo)%>"></div>
                        </div>
        <div class="activity-actions"><button class="activity-button primary" type="submit">Tapis Senarai</button><button class="activity-button secondary" type="submit" formaction="<%=contextPath%>/print-staff-activities">Cetak Senarai Ditapis</button><a class="activity-button secondary" href="<%=contextPath%>/staff-activities">Kosongkan Tapis</a></div>
                    </form>
                </div>
            </section>

            <section class="activity-card">
                <div class="activity-card-header"><h2>Senarai Aktiviti</h2></div>
                <div class="activity-table-wrap"><table class="activity-table"><thead><tr><th>Aktiviti</th><th>Jenis</th><th>Tarikh</th><th>Tempat</th><th>Bilangan Peserta</th><th>Jumlah Jam</th><th>Butiran / Tindakan</th></tr></thead><tbody>
                <% if (activities.isEmpty()) { %><tr><td colspan="7" class="activity-empty">Belum ada rekod aktiviti.</td></tr><% } else { for (Map<String,Object> a : activities) { String activityDetailId = "admin-activity-detail-" + a.get("id"); String searchable = String.valueOf(a.get("title")) + " " + a.get("type") + " " + a.get("date") + " " + a.get("location"); %>
                <tr class="activity-row" data-search="<%=actAdminEsc(searchable).toLowerCase(java.util.Locale.ROOT)%>"><td><strong><%=actAdminEsc(a.get("title"))%></strong><% if (a.get("organizer") != null) { %><span class="activity-secondary-text"><%=actAdminEsc(a.get("organizer"))%></span><% } %></td><td><span class="activity-type-pill"><%=actAdminType(a.get("type"))%></span></td><td><%=actAdminDate(a.get("date"))%></td><td><%=actAdminEsc(a.get("location")).isBlank() ? "—" : actAdminEsc(a.get("location"))%></td><td><%=actAdminEsc(a.get("attendeeCount"))%></td><td><%=actAdminEsc(a.get("totalHours"))%></td><td><div class="activity-table-actions"><button type="button" class="activity-detail-button" data-detail="<%=activityDetailId%>" aria-expanded="false">Lihat Butiran</button><a class="activity-edit-link" href="<%=contextPath%>/staff-activities?edit=<%=actAdminEsc(a.get("id"))%>">Kemas Kini</a><form method="post" action="<%=contextPath%>/staff-activities" onsubmit="return confirm('Padam aktiviti ini bersama rekod peserta?')"><input type="hidden" name="action" value="delete"><input type="hidden" name="id" value="<%=actAdminEsc(a.get("id"))%>"><button class="activity-button danger" type="submit">Padam</button></form></div></td></tr>
                <tr class="activity-detail-row" id="<%=activityDetailId%>" hidden><td colspan="7"><div class="activity-details-grid"><div class="activity-detail-item"><span>Nama aktiviti</span><strong><%=actAdminEsc(a.get("title"))%></strong></div><div class="activity-detail-item"><span>Jenis aktiviti</span><strong><%=actAdminType(a.get("type"))%></strong></div><div class="activity-detail-item"><span>Tarikh</span><strong><%=actAdminDate(a.get("date"))%></strong></div><div class="activity-detail-item"><span>Tempat</span><strong><%=actAdminEsc(a.get("location")).isBlank() ? "—" : actAdminEsc(a.get("location"))%></strong></div><div class="activity-detail-item"><span>Penganjur</span><strong><%=a.get("organizer") == null || actAdminEsc(a.get("organizer")).isBlank() ? "—" : actAdminEsc(a.get("organizer"))%></strong></div><div class="activity-detail-item"><span>Bilangan peserta</span><strong><%=actAdminEsc(a.get("attendeeCount"))%> orang</strong></div><div class="activity-detail-item"><span>Jumlah jam peserta</span><strong><%=actAdminEsc(a.get("totalHours"))%> jam</strong></div><div class="activity-detail-item activity-detail-description"><span>Penerangan / Catatan</span><strong><%=a.get("description") == null || actAdminEsc(a.get("description")).isBlank() ? "Tiada penerangan diberikan." : actAdminEsc(a.get("description"))%></strong></div></div></td></tr>
                <% } } %>
                </tbody></table></div>
            </section>
        </section>
    </main>
</div>
<script>
const staffRows=[...document.querySelectorAll('.staff-selection-row')];
document.querySelectorAll('.activity-detail-button').forEach(button=>button.addEventListener('click',()=>{const row=document.getElementById(button.dataset.detail);const willOpen=row.hidden;row.hidden=!willOpen;button.setAttribute('aria-expanded',String(willOpen));}));
const staffSearch=document.getElementById('staffSearch');
const selectedCount=document.getElementById('selectedCount');
function updateSelectedCount(){const total=staffRows.filter(row=>row.querySelector('input').checked).length;selectedCount.textContent=total+' pekerja dipilih';}
staffSearch.addEventListener('input',()=>{const query=staffSearch.value.trim().toLowerCase();staffRows.forEach(row=>row.hidden=!row.dataset.search.includes(query));});
document.getElementById('toggleVisible').addEventListener('click',()=>{const visible=staffRows.filter(row=>!row.hidden);const allSelected=visible.length>0&&visible.every(row=>row.querySelector('input').checked);visible.forEach(row=>row.querySelector('input').checked=!allSelected);updateSelectedCount();});
staffRows.forEach(row=>row.querySelector('input').addEventListener('change',updateSelectedCount));
updateSelectedCount();
</script>
</body>
</html>
