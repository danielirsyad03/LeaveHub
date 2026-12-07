<%@ page contentType="text/html;charset=UTF-8" pageEncoding="UTF-8" %>
<%@ page import="java.util.List,java.util.Map,java.sql.Timestamp,java.time.format.DateTimeFormatter" %>
<%!
    private String inventoryApprovalEscape(Object value) {
        if (value == null) return "";
        return String.valueOf(value).replace("&", "&amp;").replace("<", "&lt;")
                .replace(">", "&gt;").replace("\"", "&quot;").replace("'", "&#39;");
    }

    private String inventoryApprovalStatusLabel(String status) {
        if (status == null) return "—";
        switch (status.toUpperCase()) {
            case "PENDING": return "Menunggu Tindakan";
            case "APPROVED": return "Diluluskan";
            case "REJECTED": return "Tidak Diluluskan";
            case "CANCELLED": return "Dibatalkan";
            case "RETURNED": return "Dipulangkan";
            default: return status;
        }
    }

    private String inventoryApprovalStatusClass(String status) {
        if (status == null) return "pending";
        switch (status.toUpperCase()) {
            case "APPROVED": return "approved";
            case "REJECTED": return "rejected";
            case "CANCELLED": return "cancelled";
            case "RETURNED": return "returned";
            default: return "pending";
        }
    }
%>
<%
    if (session == null || session.getAttribute("userId") == null) {
        response.sendRedirect(request.getContextPath() + "/");
        return;
    }
    if (!"HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole")))) {
        response.sendError(HttpServletResponse.SC_FORBIDDEN);
        return;
    }

    @SuppressWarnings("unchecked")
    List<Map<String, Object>> requests =
            (List<Map<String, Object>>) request.getAttribute("requests");
    if (requests == null) requests = java.util.Collections.emptyList();

    int total = requests.size();
    int pending = 0, approved = 0, rejected = 0, cancelled = 0, returned = 0;
    for (Map<String, Object> row : requests) {
        String status = String.valueOf(row.get("status")).toUpperCase();
        if ("PENDING".equals(status)) pending++;
        else if ("APPROVED".equals(status)) approved++;
        else if ("REJECTED".equals(status)) rejected++;
        else if ("CANCELLED".equals(status)) cancelled++;
        else if ("RETURNED".equals(status)) returned++;
    }
    String selectedStatus = request.getParameter("status");
    if (selectedStatus == null) selectedStatus = "";
    selectedStatus = selectedStatus.trim().toUpperCase();
    int selectedCount = total;
    if ("PENDING".equals(selectedStatus)) selectedCount = pending;
    else if ("APPROVED".equals(selectedStatus)) selectedCount = approved;
    else if ("REJECTED".equals(selectedStatus)) selectedCount = rejected;
    else if ("CANCELLED".equals(selectedStatus)) selectedCount = cancelled;
    String success = request.getParameter("success");
    String error = request.getParameter("error");
%>
<!DOCTYPE html>
<html lang="ms">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Kelulusan Inventori - PKB</title>
<link rel="stylesheet" href="<%= request.getContextPath() %>/css/style.css?v=inventory-approval-layout-v2">
<style>
*{box-sizing:border-box}
.inventory-approval-page{width:100%;max-width:1280px;margin:0 auto;color:#424c5d;font-size:13px}
.page-top{display:flex;align-items:flex-start;justify-content:space-between;gap:20px;margin-bottom:20px}
.page-header h1{margin:0 0 5px;color:#182238;font-size:24px;font-weight:650}
.page-header p{margin:0;color:#8792a5}
.message{margin-bottom:16px;padding:12px 14px;border-radius:9px;font-size:12px}
.message.success{background:#eef8f2;border:1px solid #cfe7d8;color:#256847}
.message.error{background:#fff1f2;border:1px solid #efced3;color:#9f2f3a}
.summary-grid{display:grid;grid-template-columns:repeat(5,minmax(0,1fr));gap:12px;margin-bottom:20px}
.summary-card{padding:15px;background:#fff;border:1px solid #e1e5eb;border-radius:12px;text-decoration:none}
.summary-card.active{background:#fffafa;border-color:#e2b7bd;box-shadow:inset 3px 0 0 #a6192d}
.summary-label{display:block;margin-bottom:8px;color:#818b9d;font-size:10px;font-weight:600;text-transform:uppercase}
.summary-value{display:block;color:#1d293d;font-size:21px;font-weight:650}
.summary-description{display:block;margin-top:5px;color:#8c96a6;font-size:10.5px}
.list-card{background:#fff;border:1px solid #e1e5eb;border-radius:13px;overflow:hidden}
.list-header{display:flex;align-items:center;justify-content:space-between;gap:20px;padding:18px 20px}
.list-title h2{margin:0 0 4px;color:#273143;font-size:16px}
.list-title p{margin:0;color:#8c95a2;font-size:11.5px}
.search-box{width:310px;max-width:100%}
.search-input{width:100%;height:40px;padding:0 13px;border:1px solid #dfe4eb;border-radius:9px;outline:none}
.search-input:focus{border-color:#b66a75;box-shadow:0 0 0 3px rgba(166,25,45,.08)}
.filter-row{display:flex;gap:8px;padding:11px 20px;background:#fafbfc;border-top:1px solid #edf0f3;border-bottom:1px solid #edf0f3;overflow:auto}
.filter-pill{display:inline-flex;align-items:center;gap:6px;padding:7px 12px;background:#fff;border:1px solid #dfe4ea;border-radius:18px;color:#697589;font-size:10.5px;text-decoration:none;white-space:nowrap}
.filter-pill.active{background:#fff7f8;border-color:#e5b7be;color:#9b1729}
.filter-count{padding:2px 6px;background:#f0f2f5;border-radius:10px;font-size:9px}
.request-item{border-bottom:1px solid #edf0f3}
.request-item:last-child{border-bottom:0}
.request-summary{display:grid;grid-template-columns:1.2fr 1.1fr 1fr .8fr 24px;align-items:center;gap:16px;padding:15px 20px;cursor:pointer;list-style:none}
.request-summary::-webkit-details-marker{display:none}
.request-summary:hover{background:#fafbfc}
.summary-field-label,.info-label{margin-bottom:4px;color:#959daa;font-size:8.5px;font-weight:650;text-transform:uppercase}
.summary-field-value,.info-value{color:#465064;font-size:11.5px;line-height:1.5;word-break:break-word}
.summary-field-value.primary,.info-value.strong{color:#303a4c;font-weight:650}
.request-number{margin-top:3px;color:#9099a7;font-size:9.5px}
.expand-arrow{font-size:18px;color:#8994a5;transition:transform .2s}
.request-item[open] .expand-arrow{transform:rotate(90deg)}
.status-badge{display:inline-flex;align-items:center;gap:5px;padding:5px 9px;border-radius:20px;font-size:9.5px;font-weight:600;white-space:nowrap}
.status-dot{width:5px;height:5px;border-radius:50%;background:currentColor}
.status-pending{background:#fff7e6;color:#a86f0e}
.status-approved{background:#eaf7ef;color:#27845b}
.status-rejected{background:#fff0f1;color:#b83a46}
.status-cancelled,.status-returned{background:#f0f2f4;color:#737c89}
.request-details{padding:0 20px 18px;background:#fbfcfd}
.details-inner{padding:16px;background:#fff;border:1px solid #e5e8ed;border-radius:10px}
.info-grid{display:grid;grid-template-columns:repeat(4,minmax(0,1fr));gap:15px}
.detail-box{padding:11px 12px;background:#f8f9fa;border-radius:7px;min-width:0}
.approval-area{margin-top:15px;padding-top:15px;border-top:1px solid #eceef1}
.approval-area label{display:block;margin-bottom:7px;color:#596477;font-size:10.5px;font-weight:650}
.remark-textarea{width:100%;min-height:62px;padding:10px 12px;border:1px solid #dce0e5;border-radius:7px;resize:vertical;font:inherit}
.approval-actions{display:flex;justify-content:flex-end;gap:8px;margin-top:10px}
.btn-action{min-height:34px;padding:7px 14px;border-radius:7px;font:600 11px inherit;cursor:pointer}
.btn-reject{background:#fff;border:1px solid #e2bfc4;color:#a52f3b}
.btn-approve{background:#9f192c;border:1px solid #9f192c;color:#fff}
.decision-box{margin-top:13px;padding:11px 12px;border:1px solid #eceef1;border-radius:7px;background:#f8f9fa;font-size:11px}
.empty-state{padding:55px 20px;text-align:center;color:#929baa}
.search-empty{display:none;padding:28px;text-align:center;color:#929baa}
.back-link{display:inline-flex;margin-top:16px;padding:10px 14px;background:#fff;border:1px solid #dfe4eb;border-radius:8px;color:#7e1020;text-decoration:none;font-size:11px;font-weight:600}
.back-link:hover{background:#fff7f8}
@media(max-width:900px){.summary-grid{grid-template-columns:repeat(3,minmax(0,1fr))}.request-summary{grid-template-columns:1fr 1fr}.info-grid{grid-template-columns:repeat(2,minmax(0,1fr))}}
@media(max-width:650px){
.app-layout{width:100%;min-width:0}.main-content{width:auto;max-width:100%;min-width:0;margin-left:0;padding:74px 13px 28px}
.inventory-approval-page{width:100%;max-width:100%;min-width:0}
.page-top{position:relative;display:block;min-height:48px;margin-bottom:18px}.page-header{width:100%;padding-right:98px}
.page-header h1{font-size:23px;line-height:1.2}.page-header p{font-size:13px;line-height:1.45}
.summary-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:10px;margin-bottom:14px}.summary-card{min-height:78px;padding:11px 12px}
.summary-label{margin-bottom:5px;font-size:9px}.summary-value{font-size:20px;line-height:1.1}.summary-description{margin-top:3px;font-size:9.5px;line-height:1.3}
.list-header{display:flex;flex-direction:column;align-items:stretch;gap:12px;padding:14px}.search-box{width:100%}.filter-row{padding:9px 12px}
.request-summary{grid-template-columns:repeat(2,minmax(0,1fr));gap:10px 12px;padding:13px}
.request-summary>div:first-child{grid-column:1/-1;padding-bottom:8px;border-bottom:1px solid #edf0f3}
.request-summary>div:last-of-type{justify-self:start}.request-summary .expand-arrow{justify-self:end}
.summary-field-label,.info-label{font-size:8px}.summary-field-value,.info-value{font-size:11px}
.request-details{padding:0 12px 12px}.details-inner{padding:12px}.info-grid{grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
.approval-actions{flex-direction:row;justify-content:stretch}.btn-action{width:auto;flex:1}
}
</style>
</head>
<body>
<div class="app-layout">
<%@ include file="includes/sidebar.jspf" %>
<main class="main-content">
<div class="inventory-approval-page">
    <div class="page-top">
        <div class="page-header">
            <h1>Kelulusan Inventori</h1>
            <p>Semak dan proses permohonan pengambilan inventori staf.</p>
        </div>
        <%@ include file="includes/header-actions.jspf" %>
    </div>

    <% if ("approve".equals(success)) { %>
        <div class="message success">Permohonan berjaya diluluskan dan stok telah dikemas kini.</div>
    <% } else if ("reject".equals(success)) { %>
        <div class="message success">Permohonan berjaya ditolak.</div>
    <% } %>
    <% if ("stock".equals(error)) { %>
        <div class="message error">Stok tidak mencukupi untuk meluluskan permohonan. Permohonan masih menunggu tindakan.</div>
    <% } else if ("stale".equals(error)) { %>
        <div class="message error">Permohonan ini telah diproses atau tidak lagi tersedia.</div>
    <% } else if ("invalid".equals(error)) { %>
        <div class="message error">Maklumat tindakan tidak sah.</div>
    <% } %>

    <div class="summary-grid">
        <%
            String[][] cards = {
                {"", "Semua", String.valueOf(total), "Keseluruhan permohonan"},
                {"PENDING", "Menunggu Keputusan", String.valueOf(pending), "Perlu tindakan"},
                {"APPROVED", "Diluluskan", String.valueOf(approved), "Permohonan diluluskan"},
                {"REJECTED", "Tidak Diluluskan", String.valueOf(rejected), "Permohonan ditolak"},
                {"CANCELLED", "Dibatalkan", String.valueOf(cancelled), "Permohonan dibatalkan"}
            };
            for (String[] card : cards) {
                String href = request.getContextPath() + "/inventory-request-admin"
                        + (card[0].isEmpty() ? "" : "?status=" + card[0]);
        %>
        <a href="<%= href %>" class="summary-card <%= card[0].equals(selectedStatus) ? "active" : "" %>">
            <span class="summary-label"><%= card[1] %></span>
            <span class="summary-value"><%= card[2] %></span>
            <span class="summary-description"><%= card[3] %></span>
        </a>
        <% } %>
    </div>

    <section class="list-card">
        <div class="list-header">
            <div class="list-title">
                <h2>Permohonan Inventori Staf</h2>
                <p>Pilih permohonan untuk melihat maklumat dan tindakan.</p>
            </div>
            <div class="search-box">
                <input id="inventorySearch" class="search-input" placeholder="Cari nama, barang, kod..." oninput="filterInventoryRequests()">
            </div>
        </div>

        <div class="filter-row">
            <%
                String[][] filters = {
                    {"", "Semua", String.valueOf(total)},
                    {"PENDING", "Menunggu Tindakan", String.valueOf(pending)},
                    {"APPROVED", "Diluluskan", String.valueOf(approved)},
                    {"REJECTED", "Tidak Diluluskan", String.valueOf(rejected)},
                    {"CANCELLED", "Dibatalkan", String.valueOf(cancelled)}
                };
                for (String[] filter : filters) {
                    String href = request.getContextPath() + "/inventory-request-admin"
                            + (filter[0].isEmpty() ? "" : "?status=" + filter[0]);
            %>
            <a href="<%= href %>" class="filter-pill <%= filter[0].equals(selectedStatus) ? "active" : "" %>">
                <%= filter[1] %><span class="filter-count"><%= filter[2] %></span>
            </a>
            <% } %>
        </div>

        <div id="inventoryRequestList">
        <% if (requests.isEmpty() || (!selectedStatus.isEmpty() && selectedCount == 0)) { %>
            <div class="empty-state"><h3>Tiada permohonan</h3><p>Tiada rekod permohonan inventori ditemui.</p></div>
        <% } else {
            DateTimeFormatter dateFormatter = DateTimeFormatter.ofPattern("dd/MM/yyyy, hh:mm a");
            for (Map<String,Object> row : requests) {
                String rowStatus = String.valueOf(row.get("status")).toUpperCase();
                if (!selectedStatus.isEmpty() && !selectedStatus.equals(rowStatus)) continue;
                Object at = row.get("requested_at");
                String date = at instanceof Timestamp
                        ? ((Timestamp) at).toLocalDateTime().format(dateFormatter)
                        : inventoryApprovalEscape(at);
                String searchText = String.valueOf(row.get("requester_name")) + " "
                        + String.valueOf(row.get("item_name")) + " "
                        + String.valueOf(row.get("item_code")) + " "
                        + String.valueOf(row.get("purpose"));
        %>
            <details class="request-item" data-status="<%= rowStatus %>" data-search="<%= inventoryApprovalEscape(searchText).toLowerCase() %>">
                <summary class="request-summary">
                    <div>
                        <div class="summary-field-label">Pemohon</div>
                        <div class="summary-field-value primary"><%= inventoryApprovalEscape(row.get("requester_name")) %></div>
                        <div class="request-number">Permohonan #INV-<%= inventoryApprovalEscape(row.get("id")) %></div>
                    </div>
                    <div>
                        <div class="summary-field-label">Barang Inventori</div>
                        <div class="summary-field-value primary"><%= inventoryApprovalEscape(row.get("item_name")) %></div>
                        <div class="request-number">Kod: <%= inventoryApprovalEscape(row.get("item_code")) %></div>
                    </div>
                    <div>
                        <div class="summary-field-label">Kuantiti &amp; Tarikh</div>
                        <div class="summary-field-value"><%= inventoryApprovalEscape(row.get("quantity")) %> <%= inventoryApprovalEscape(row.get("unit")) %></div>
                        <div class="request-number"><%= date %></div>
                    </div>
                    <div>
                        <span class="status-badge status-<%= inventoryApprovalStatusClass(rowStatus) %>">
                            <span class="status-dot"></span><%= inventoryApprovalStatusLabel(rowStatus) %>
                        </span>
                    </div>
                    <span class="expand-arrow">›</span>
                </summary>
                <div class="request-details">
                    <div class="details-inner">
                        <div class="info-grid">
                            <div class="detail-box"><div class="info-label">Pemohon</div><div class="info-value strong"><%= inventoryApprovalEscape(row.get("requester_name")) %></div></div>
                            <div class="detail-box"><div class="info-label">Barang</div><div class="info-value strong"><%= inventoryApprovalEscape(row.get("item_name")) %></div></div>
                            <div class="detail-box"><div class="info-label">Kategori</div><div class="info-value"><%= inventoryApprovalEscape(row.get("category")) %></div></div>
                            <div class="detail-box"><div class="info-label">Kuantiti Dimohon</div><div class="info-value"><%= inventoryApprovalEscape(row.get("quantity")) %> <%= inventoryApprovalEscape(row.get("unit")) %></div></div>
                            <div class="detail-box"><div class="info-label">Tarikh Permohonan</div><div class="info-value"><%= date %></div></div>
                            <div class="detail-box"><div class="info-label">Tujuan</div><div class="info-value"><%= inventoryApprovalEscape(row.get("purpose")) %></div></div>
                            <% if (row.get("remarks") != null && !String.valueOf(row.get("remarks")).isBlank()) { %>
                            <div class="detail-box"><div class="info-label">Catatan</div><div class="info-value"><%= inventoryApprovalEscape(row.get("remarks")) %></div></div>
                            <% } %>
                        </div>
                        <% if ("PENDING".equals(rowStatus)) { %>
                        <form class="approval-area" method="post" action="<%= request.getContextPath() %>/inventory-request-admin">
                            <input type="hidden" name="request_id" value="<%= inventoryApprovalEscape(row.get("id")) %>">
                            <label for="remarks-<%= inventoryApprovalEscape(row.get("id")) %>">Catatan HR (pilihan)</label>
                            <textarea class="remark-textarea" id="remarks-<%= inventoryApprovalEscape(row.get("id")) %>" name="remarks" maxlength="500" placeholder="Masukkan catatan jika perlu"></textarea>
                            <div class="approval-actions">
                                <button class="btn-action btn-reject" name="action" value="reject" onclick="return confirm('Tolak permohonan ini?')">Tolak Permohonan</button>
                                <button class="btn-action btn-approve" name="action" value="approve">Luluskan Permohonan</button>
                            </div>
                        </form>
                        <% } else { %>
                        <div class="decision-box">Status permohonan: <strong><%= inventoryApprovalStatusLabel(rowStatus) %></strong></div>
                        <% } %>
                    </div>
                </div>
            </details>
        <% } } %>
        </div>
        <div id="inventorySearchEmpty" class="search-empty">Tiada permohonan sepadan dengan carian ini.</div>
    </section>
    <a class="back-link" href="<%= request.getContextPath() %>/inventory-admin">Kembali ke Pengurusan Inventori</a>
</div>
</main>
</div>
<script>
function filterInventoryRequests(){
    const field=document.getElementById("inventorySearch");
    const filter=(field?field.value:"").trim().toLowerCase();
    const rows=Array.from(document.querySelectorAll(".request-item"));
    let visible=0;
    rows.forEach(row=>{
        const show=(!filter||(row.dataset.search||"").includes(filter));
        row.style.display=show?"":"none";
        if(show)visible++;
    });
    const empty=document.getElementById("inventorySearchEmpty");
    if(empty)empty.style.display=rows.length>0&&visible===0?"block":"none";
}
</script>
</body>
</html>
