<%@ page contentType="text/html;charset=UTF-8" %>
<%@ page import="java.util.*" %>
<%!
    private String deviceEsc(Object value) {
        if (value == null) return "";
        return String.valueOf(value).replace("&", "&amp;").replace("\"", "&quot;").replace("<", "&lt;").replace(">", "&gt;").replace("'", "&#39;");
    }
%>
<%
    @SuppressWarnings("unchecked")
    List<Map<String,Object>> devices = (List<Map<String,Object>>) request.getAttribute("devices");
    if (devices == null) devices = List.of();
    String generatedAssetCode = request.getParameter("success");
%>
<!DOCTYPE html>
<html lang="ms">
<head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width,initial-scale=1.0">
<title>Pengurusan Telefon Pintar - PKB</title><link rel="stylesheet" href="<%=request.getContextPath()%>/css/style.css">
<style>
.device-page{max-width:1450px;margin:0 auto}.device-header{display:flex;justify-content:space-between;align-items:flex-start;gap:24px;margin-bottom:24px}.device-header h1{margin:0 0 7px;color:#172033;font-size:28px}.device-header p{margin:0;color:#7d8799;font-size:14px}.device-actions{display:flex;gap:10px;align-items:center}.device-card{margin-bottom:20px;overflow:hidden;background:#fff;border:1px solid #e3e7ed;border-radius:13px;box-shadow:0 6px 20px rgba(27,39,61,.035)}.device-card-head{padding:18px 21px;border-bottom:1px solid #edf0f4}.device-card-head h2{margin:0 0 4px;font-size:15px;color:#283347}.device-card-head p{margin:0;color:#8791a0;font-size:11px}.device-form{padding:20px 21px;display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:12px;align-items:end}.device-form label{display:block;margin:0 0 6px;color:#596477;font-size:10px;font-weight:700}.device-form input,.device-row select{width:100%;height:39px;padding:0 10px;border:1px solid #dce1e8;border-radius:7px;background:#fff;color:#303a4c;box-sizing:border-box}.btn{height:39px;padding:0 14px;border:1px solid #a51d30;border-radius:7px;background:#a51d30;color:white;font-size:11px;font-weight:700;cursor:pointer}.table-wrap{overflow:auto}.device-table{width:100%;border-collapse:collapse;font-size:11px}.device-table th{padding:12px 15px;background:#f8f9fb;color:#818b9b;text-align:left;font-size:9px;letter-spacing:.4px;text-transform:uppercase}.device-table td{padding:13px 15px;border-top:1px solid #edf0f4;color:#465064;vertical-align:middle}.status{display:inline-flex;padding:5px 9px;border-radius:20px;font-size:9px;font-weight:700}.available{background:#eaf7ef;color:#27845b}.pending{background:#fff6e5;color:#a56d0b}.assigned{background:#edf3ff;color:#4163a7}.inactive{background:#f0f2f5;color:#747e8c}.device-row{display:flex;gap:7px;align-items:center;min-width:190px}.device-row select{height:34px;font-size:10px}.device-row .btn{height:34px}.empty{padding:32px;text-align:center;color:#8791a0;font-size:12px}
.device-success{margin:0 0 16px;padding:12px 15px;border:1px solid #cce6d5;border-radius:9px;background:#eff9f2;color:#26734a;font-size:12px;font-weight:600}
@media(max-width:900px){.device-form{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:650px){.device-header{flex-direction:column}.device-header h1{font-size:23px}.device-form{grid-template-columns:1fr;padding:16px}.device-card-head{padding:16px}}
</style></head>
<body><%@ include file="includes/sidebar.jspf" %><main class="main-content"><div class="device-page">
<header class="device-header"><div><h1>Pengurusan Telefon Pintar</h1><p>Daftar peranti syarikat dan tetapkan peranti yang boleh dipohon oleh staf.</p></div><div class="device-actions"><div class="header-actions"><%@ include file="includes/header-actions.jspf" %></div></div></header>
<%if(generatedAssetCode!=null&&!generatedAssetCode.isBlank()){%><div class="device-success">Peranti berjaya didaftarkan. Kod aset dijana: <%=deviceEsc(generatedAssetCode)%></div><%}%>
<section class="device-card"><div class="device-card-head"><h2>Daftar Peranti</h2><p>Kod aset dijana secara automatik. Nombor siri dan IMEI direkodkan oleh pentadbiran.</p></div>
<form class="device-form" method="post" action="<%=request.getContextPath()%>/phone-devices"><input type="hidden" name="action" value="add"><div><label for="device-model">Model Telefon</label><input id="device-model" name="device_model" maxlength="180" required></div><div><label for="serial-no">No. Siri (S/N)</label><input id="serial-no" name="serial_no" maxlength="120" required></div><div><label for="imei">No. IMEI</label><input id="imei" name="imei" maxlength="40" required></div><button class="btn" type="submit">Tambah Peranti</button></form></section>
<section class="device-card"><div class="device-card-head"><h2>Inventori Telefon Pintar</h2><p><%=devices.size()%> peranti berdaftar</p></div><div class="table-wrap"><table class="device-table"><thead><tr><th>Kod Aset</th><th>Model</th><th>No. Siri</th><th>IMEI</th><th>Status</th><th>Tindakan</th></tr></thead><tbody>
<%if(devices.isEmpty()){%><tr><td colspan="6" class="empty">Belum ada peranti didaftarkan.</td></tr><%}else for(Map<String,Object> d:devices){String state=String.valueOf(d.get("availability_status"));String label="AVAILABLE".equals(state)?"Tersedia":"PENDING".equals(state)?"Menunggu Kelulusan":"ASSIGNED".equals(state)?"Digunakan":"Tidak Aktif";String stateClass="AVAILABLE".equals(state)?"available":"PENDING".equals(state)?"pending":"ASSIGNED".equals(state)?"assigned":"inactive";%>
<tr><td><%=deviceEsc(d.get("asset_code"))%></td><td><%=deviceEsc(d.get("device_model"))%></td><td><%=deviceEsc(d.get("serial_no"))%></td><td><%=deviceEsc(d.get("imei"))%></td><td><span class="status <%=stateClass%>"><%=label%></span></td><td><%if(!"PENDING".equals(state)){%><form class="device-row" method="post" action="<%=request.getContextPath()%>/phone-devices"><input type="hidden" name="action" value="status"><input type="hidden" name="id" value="<%=deviceEsc(d.get("id"))%>"><select name="availability_status" aria-label="Status peranti"><option value="AVAILABLE" <%= "AVAILABLE".equals(state)?"selected":"" %>>Tersedia</option><option value="ASSIGNED" <%= "ASSIGNED".equals(state)?"selected":"" %>>Digunakan</option><option value="INACTIVE" <%= "INACTIVE".equals(state)?"selected":"" %>>Tidak Aktif</option></select><button class="btn" type="submit">Simpan</button></form><%}else{%><span style="color:#8791a0">Menunggu keputusan permohonan</span><%}%></td></tr>
<%}%></tbody></table></div></section></div></main></body></html>
