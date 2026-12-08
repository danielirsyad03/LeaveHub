<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.Map,java.text.SimpleDateFormat,java.sql.Timestamp,java.sql.Date" %>
<%!
    private String phonePrintEscape(Object value) {
        if (value == null) return "—";
        return String.valueOf(value).replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;").replace("'", "&#39;");
    }
    private String phonePrintDate(Object value, boolean includeTime) {
        if (value == null) return "—";
        java.util.Date date;
        if (value instanceof Timestamp) date = new java.util.Date(((Timestamp) value).getTime());
        else if (value instanceof Date) date = new java.util.Date(((Date) value).getTime());
        else if (value instanceof java.util.Date) date = (java.util.Date) value;
        else return phonePrintEscape(value);
        return new SimpleDateFormat(includeTime ? "dd/MM/yyyy HH:mm" : "dd/MM/yyyy").format(date);
    }
%>
<%
    @SuppressWarnings("unchecked")
    Map<String,Object> phoneApplication = (Map<String,Object>) request.getAttribute("application");
    if (phoneApplication == null) { response.sendError(404); return; }
    String status = String.valueOf(phoneApplication.get("status"));
    boolean approved = "APPROVED".equals(status);
    boolean rejected = "REJECTED".equals(status);
    String statusLabel = approved ? "DILULUSKAN" : rejected ? "TIDAK DILULUSKAN" : "MENUNGGU KELULUSAN";
    String statusClass = approved ? "approved" : rejected ? "rejected" : "pending";
    String backPath = "HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole"))) ? "/phone-approval" : "/my-phone-applications";
    Object submissionDate = phoneApplication.get("created_at");
    Object reviewDate = phoneApplication.get("reviewed_at");
%>
<!DOCTYPE html>
<html lang="ms">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>Borang Perakuan Telefon Pintar - <%=phonePrintEscape(phoneApplication.get("application_no"))%></title>
<style>
*{box-sizing:border-box}html,body{margin:0;padding:0}body{padding:26px;background:#f3f5f8;color:#111827;font-family:Arial,Helvetica,sans-serif;font-size:13px}.page-wrapper{width:100%;max-width:1150px;margin:0 auto}.screen-toolbar{display:flex;align-items:center;justify-content:space-between;gap:18px;margin-bottom:16px;padding:15px 18px;background:#fff;border:1px solid #dfe4ea;border-radius:12px;box-shadow:0 4px 16px rgba(15,23,42,.04)}.toolbar-title{margin:0 0 5px;color:#111827;font-size:17px;font-weight:700}.toolbar-description{margin:0;color:#7b8798;font-size:12px}.toolbar-actions{display:flex;gap:9px;flex-shrink:0}.btn{min-height:40px;padding:0 17px;display:inline-flex;align-items:center;justify-content:center;border:1px solid #d7dde5;border-radius:8px;background:white;color:#25364d;font-size:12px;font-weight:700;text-decoration:none;white-space:nowrap;cursor:pointer}.btn-primary{background:#970d20;border-color:#970d20;color:white}.print-document{padding:30px 34px;background:#fff;border:1px solid #dfe4ea;border-radius:12px;box-shadow:0 4px 16px rgba(15,23,42,.04)}.company-header{display:flex;align-items:center;gap:22px;padding:0 4px 17px;border-bottom:3px solid #970d20}.company-logo{width:140px;max-width:140px;height:auto;object-fit:contain;flex-shrink:0}.company-name{margin:0 0 5px;color:#970d20;font-size:24px;font-weight:700}.company-details{margin:0;color:#718096;font-size:12px}.document-title{margin:20px 0 18px;text-align:center}.document-title h1{margin:0 0 7px;color:#172033;font-size:19px;line-height:1.35}.application-number{margin:0;color:#718096;font-size:12px}.application-number strong{color:#970d20}.device-banner{display:grid;grid-template-columns:1fr auto;gap:18px;align-items:center;margin:0 0 18px;padding:13px 15px;border:1px solid #e3e7ed;border-radius:8px;background:#fafbfc}.device-data{display:grid;grid-template-columns:repeat(3,minmax(0,1fr));gap:12px}.device-data-label,.approval-label{display:block;margin-bottom:4px;color:#7b8798;font-size:9px;font-weight:700;letter-spacing:.35px;text-transform:uppercase}.device-data-value{color:#263043;font-size:11px;font-weight:700;overflow-wrap:anywhere}.asset-number{padding:9px 12px;border:1px solid #dfe4ea;border-radius:7px;background:#fff;color:#718096;font-size:10px;line-height:1.55}.asset-number strong{color:#970d20;font-size:11px}.section{margin:0 0 13px}.section-title{padding:9px 13px;background:#970d20;color:#fff;border-radius:5px 5px 0 0;font-size:10px;font-weight:700;letter-spacing:.3px;text-transform:uppercase}.detail-table{width:100%;border-collapse:collapse;table-layout:fixed}.detail-table td{padding:8px 11px;border:1px solid #dfe4ea;font-size:10.5px;line-height:1.4;vertical-align:top;overflow-wrap:anywhere}.detail-table .label{width:29%;background:#f5f6f8;color:#34465d;font-weight:700}.detail-table .value{background:#fff;color:#111827}.declaration-copy{padding:13px 15px;border:1px solid #dfe4ea;border-top:0;font-size:10.5px;line-height:1.55}.declaration-copy p{margin:0 0 9px;text-align:justify}.declaration-copy p:last-child{margin-bottom:0}.declaration-list{margin:5px 0 9px 18px;padding:0}.declaration-list li{padding-left:2px;margin:2px 0}.approval-box{margin-top:14px;border:1px solid #b9c8d9;border-radius:6px;overflow:hidden;break-inside:avoid}.approval-header{padding:9px 13px;background:#edf2f7;color:#34465d;border-bottom:1px solid #d5dee8;font-size:10px;font-weight:700}.approval-content{padding:13px}.approval-grid{display:grid;grid-template-columns:1fr 1.1fr 1fr;gap:14px}.approval-value{color:#172033;font-size:11px;font-weight:600;line-height:1.45;overflow-wrap:anywhere}.status-badge{display:inline-flex;padding:5px 9px;border-radius:16px;font-size:9px;font-weight:800}.status-badge.approved{background:#e6f5eb;color:#207345}.status-badge.rejected{background:#fff0f1;color:#a62936}.status-badge.pending{background:#fff5df;color:#946300}.electronic-note{margin-top:10px;padding:9px 11px;border-left:3px solid #970d20;background:#fafbfc;color:#687386;font-size:9.5px;line-height:1.5}.approval-remark{margin-top:10px;padding-top:9px;border-top:1px solid #e4e8ee}.system-note{margin-top:15px;padding-top:10px;border-top:1px solid #dfe4ea;color:#7b8798;text-align:center;font-size:9px;line-height:1.5}.system-note strong{color:#465064}
@page{size:A4;margin:13mm}
@media print{body{padding:0;background:#fff;font-size:11px}.page-wrapper{max-width:none}.screen-toolbar{display:none}.print-document{padding:0;border:0;border-radius:0;box-shadow:none}.company-header{padding-bottom:12px}.company-logo{width:118px}.company-name{font-size:20px}.document-title{margin:15px 0 13px}.document-title h1{font-size:16px}.device-banner{margin-bottom:12px;padding:9px 11px}.section{margin-bottom:9px}.section-title{padding:7px 10px}.detail-table td{padding:6px 8px;font-size:9px}.declaration-copy{padding:10px 12px;font-size:9px}.approval-box{margin-top:10px}.approval-header{padding:7px 10px}.approval-content{padding:10px}.approval-grid{gap:10px}.approval-value{font-size:9px}.electronic-note,.system-note{font-size:8px}.section,.device-banner,.approval-box,.system-note{break-inside:avoid;page-break-inside:avoid}}
@media(max-width:700px){body{padding:12px}.screen-toolbar{align-items:flex-start;flex-direction:column}.toolbar-actions{width:100%}.toolbar-actions .btn{flex:1}.print-document{padding:18px}.company-header{gap:13px}.company-logo{width:95px}.company-name{font-size:18px}.device-banner{grid-template-columns:1fr}.device-data{grid-template-columns:1fr 1fr}.approval-grid{grid-template-columns:1fr 1fr}}
</style>
</head>
<body>
<div class="page-wrapper">
    <div class="screen-toolbar">
        <div><h2 class="toolbar-title">Perakuan Penggunaan Telefon Pintar</h2><p class="toolbar-description">Cetak borang perakuan telefon pintar atau kembali ke senarai permohonan.</p></div>
        <div class="toolbar-actions"><button class="btn btn-primary" type="button" onclick="window.print()">Cetak Borang</button><a class="btn" href="<%=request.getContextPath()%><%=backPath%>">Kembali</a></div>
    </div>

    <article class="print-document">
        <header class="company-header">
            <img class="company-logo" src="<%=request.getContextPath()%>/images/logo-pkb.png" alt="Logo Permodalan Kedah Berhad">
            <div><h2 class="company-name">Permodalan Kedah Berhad</h2><p class="company-details">PKB Staff Management System</p></div>
        </header>
        <div class="document-title">
            <h1>PERAKUAN PENGGUNAAN TELEFON PINTAR<br>HAK MILIK PERMODALAN KEDAH BERHAD</h1>
            <p class="application-number">No. Permohonan: <strong><%=phonePrintEscape(phoneApplication.get("application_no"))%></strong></p>
        </div>

        <div class="device-banner">
            <div class="device-data">
                <div><span class="device-data-label">Model Telefon</span><span class="device-data-value"><%=phonePrintEscape(phoneApplication.get("device_model"))%></span></div>
                <div><span class="device-data-label">No. Siri (S/N)</span><span class="device-data-value"><%=phonePrintEscape(phoneApplication.get("serial_no"))%></span></div>
                <div><span class="device-data-label">No. IMEI</span><span class="device-data-value"><%=phonePrintEscape(phoneApplication.get("imei"))%></span></div>
            </div>
            <div class="asset-number">Kod Aset<br><strong><%=phonePrintEscape(phoneApplication.get("asset_code"))%></strong></div>
        </div>

        <section class="section">
            <div class="section-title">A. Maklumat Pemohon</div>
            <table class="detail-table"><tbody>
                <tr><td class="label">Nama Pemohon</td><td class="value"><%=phonePrintEscape(phoneApplication.get("applicant_name"))%></td></tr>
                <tr><td class="label">No. Kad Pengenalan</td><td class="value"><%=phonePrintEscape(phoneApplication.get("identity_no"))%></td></tr>
                <tr><td class="label">Jawatan</td><td class="value"><%=phonePrintEscape(phoneApplication.get("applicant_position"))%></td></tr>
                <tr><td class="label">No. Telefon</td><td class="value"><%=phonePrintEscape(phoneApplication.get("phone_no"))%></td></tr>
            </tbody></table>
        </section>

        <section class="section">
            <div class="section-title">B. Maklumat Penggunaan</div>
            <table class="detail-table"><tbody>
                <tr><td class="label">Tempoh Penggunaan</td><td class="value"><%=phonePrintDate(phoneApplication.get("start_date"),false)%> hingga <%=phonePrintDate(phoneApplication.get("end_date"),false)%></td></tr>
                <tr><td class="label">Tujuan Penggunaan</td><td class="value"><%=phonePrintEscape(phoneApplication.get("purpose"))%></td></tr>
            </tbody></table>
        </section>

        <section class="section">
            <div class="section-title">C. Pengakuan Pemohon</div>
            <div class="declaration-copy">
                <p>Saya seperti nama di atas memohon untuk menggunakan telefon pintar <strong><%=phonePrintEscape(phoneApplication.get("device_model"))%></strong> milik Permodalan Kedah Berhad (PKB) bagi tujuan yang dinyatakan di atas.</p>
                <p><strong>2.</strong> Saya memahami bahawa telefon pintar tersebut merupakan Hak Milik Permodalan Kedah Berhad yang dipinjamkan kepada saya. Sepanjang saya berkhidmat bersama PKB, saya tertakluk kepada garis panduan berkenaan telefon pintar tersebut.</p>
                <p><strong>3.</strong> Dengan ini saya berjanji akan menjaga telefon pintar ini dengan baik dan mematuhi garis panduan seperti berikut:</p>
                <ol class="declaration-list" type="i"><li>Akan menjaga telefon pintar ini sebaik mungkin;</li><li>Tidak meminjamkan telefon pintar ini kepada orang lain;</li><li>Tidak menconteng, merosakkan atau menghilangkan telefon pintar ini;</li><li>Menggunakan telefon pintar ini hanya untuk tugasan rasmi syarikat PKB;</li><li>Memulangkan telefon pintar ini sekiranya tidak menggunakannya.</li></ol>
                <p><strong>4.</strong> Sekiranya saya melanggar peraturan atau telefon pintar hilang atau rosak disebabkan kecuaian, pihak PKB berhak mengambil tindakan atau meminta saya membaiki telefon pintar tersebut menggunakan kos sendiri atau menggantikannya dengan telefon pintar yang senilai sekiranya rosak atau hilang.</p>
            </div>
        </section>

        <section class="approval-box">
            <div class="approval-header">D. Pengesahan dan Keputusan</div>
            <div class="approval-content">
                <div class="approval-grid">
                    <div><span class="approval-label">Pengesahan Elektronik Pemohon</span><div class="approval-value"><%=phonePrintEscape(phoneApplication.get("applicant_name"))%></div></div>
                    <div><span class="approval-label">Tarikh Permohonan</span><div class="approval-value"><%=phonePrintDate(submissionDate,false)%></div></div>
                    <div><span class="approval-label">Status Permohonan</span><span class="status-badge <%=statusClass%>"><%=statusLabel%></span></div>
                </div>
                <div class="electronic-note">Pengesahan pemohon direkodkan melalui akaun staf semasa penghantaran permohonan. Ia menggantikan tandatangan tulisan tangan pada cetakan ini.</div>
                <div class="approval-remark">
                    <div class="approval-grid">
                        <div><span class="approval-label">Keputusan Pentadbiran</span><div class="approval-value"><%=approved?"Diluluskan":rejected?"Tidak diluluskan":"Menunggu keputusan pentadbiran"%></div></div>
                        <div><span class="approval-label">Diproses Oleh</span><div class="approval-value"><%=approved||rejected?phonePrintEscape(phoneApplication.get("reviewer_name")):"Belum diproses"%></div></div>
                        <div><span class="approval-label">Tarikh Keputusan</span><div class="approval-value"><%=approved||rejected?phonePrintDate(reviewDate,true):"Belum diproses"%></div></div>
                    </div>
                    <% if (phoneApplication.get("admin_remarks") != null && !String.valueOf(phoneApplication.get("admin_remarks")).isBlank()) { %>
                    <div style="margin-top:10px"><span class="approval-label">Catatan Pentadbiran</span><div class="approval-value"><%=phonePrintEscape(phoneApplication.get("admin_remarks"))%></div></div>
                    <% } %>
                </div>
            </div>
        </section>

        <footer class="system-note">Borang ini dijana melalui <strong>Sistem Pengurusan Staf Permodalan Kedah Berhad</strong>.<br>No. Permohonan: <strong><%=phonePrintEscape(phoneApplication.get("application_no"))%></strong></footer>
    </article>
</div>
</body>
</html>
