package com.leavehub;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import jakarta.servlet.http.HttpSession;
import java.io.IOException;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

@WebServlet("/inventory-request-admin")
public class InventoryRequestAdminServlet extends HttpServlet {
    private static final long serialVersionUID = 1L;

    private boolean requireHr(HttpServletRequest request, HttpServletResponse response)
            throws IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect(request.getContextPath() + "/");
            return false;
        }
        if (!"HR".equalsIgnoreCase(String.valueOf(session.getAttribute("userRole")))) {
            response.sendError(HttpServletResponse.SC_FORBIDDEN);
            return false;
        }
        return true;
    }

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        if (!requireHr(request, response)) return;
        List<Map<String, Object>> requests = new ArrayList<>();
        String sql = """
                SELECT r.id, r.user_id, r.item_id, r.quantity, r.purpose, r.status,
                       r.remarks, r.requested_at, i.item_code, i.item_name,
                       i.category, i.unit, u.name AS requester_name
                FROM inventory_requests r
                JOIN inventory_items i ON i.id = r.item_id
                JOIN users u ON u.id = r.user_id
                WHERE r.status <> 'RETURNED'
                ORDER BY r.requested_at DESC, r.id DESC
                """;
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Map<String, Object> row = new HashMap<>();
                row.put("id", rs.getInt("id"));
                row.put("user_id", rs.getInt("user_id"));
                row.put("item_id", rs.getInt("item_id"));
                row.put("quantity", rs.getInt("quantity"));
                row.put("purpose", rs.getString("purpose"));
                row.put("status", rs.getString("status"));
                row.put("remarks", rs.getString("remarks"));
                row.put("requested_at", rs.getTimestamp("requested_at"));
                row.put("item_code", rs.getString("item_code"));
                row.put("item_name", rs.getString("item_name"));
                row.put("category", rs.getString("category"));
                row.put("unit", rs.getString("unit"));
                row.put("requester_name", rs.getString("requester_name"));
                requests.add(row);
            }
        } catch (SQLException e) {
            throw new ServletException("Tidak dapat memuatkan permohonan inventori.", e);
        }
        request.setAttribute("requests", requests);
        request.getRequestDispatcher("/inventory-request-admin.jsp").forward(request, response);
    }

    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        request.setCharacterEncoding("UTF-8");
        if (!requireHr(request, response)) return;
        HttpSession session = request.getSession(false);
        int reviewerId = Integer.parseInt(String.valueOf(session.getAttribute("userId")));
        int requestId;
        try {
            requestId = Integer.parseInt(request.getParameter("request_id"));
        } catch (Exception e) {
            response.sendRedirect(request.getContextPath() + "/inventory-request-admin?error=invalid");
            return;
        }
        String action = request.getParameter("action");
        String remarks = request.getParameter("remarks");
        if (remarks == null) remarks = "";
        remarks = remarks.trim();
        if (!"approve".equals(action) && !"reject".equals(action)) {
            response.sendRedirect(request.getContextPath() + "/inventory-request-admin?error=invalid");
            return;
        }

        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                int itemId;
                int userId;
                int quantity;
                String purpose;
                try (PreparedStatement ps = con.prepareStatement("""
                        SELECT item_id, user_id, quantity, purpose
                        FROM inventory_requests
                        WHERE id = ? AND status = 'PENDING'
                        FOR UPDATE
                        """)) {
                    ps.setInt(1, requestId);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (!rs.next()) throw new IllegalStateException("not-pending");
                        itemId = rs.getInt("item_id");
                        userId = rs.getInt("user_id");
                        quantity = rs.getInt("quantity");
                        purpose = rs.getString("purpose");
                    }
                }

                String nextStatus = "approve".equals(action) ? "APPROVED" : "REJECTED";
                if ("APPROVED".equals(nextStatus)) {
                    int available;
                    int total;
                    String itemStatus;
                    String itemName;
                    String unit;
                    try (PreparedStatement ps = con.prepareStatement("""
                            SELECT available_quantity, quantity, status, item_name, unit
                            FROM inventory_items WHERE id = ? FOR UPDATE
                            """)) {
                        ps.setInt(1, itemId);
                        try (ResultSet rs = ps.executeQuery()) {
                            if (!rs.next()) throw new IllegalStateException("item-missing");
                            available = rs.getInt("available_quantity");
                            total = rs.getInt("quantity");
                            itemStatus = rs.getString("status");
                            itemName = rs.getString("item_name");
                            unit = rs.getString("unit");
                        }
                    }
                    if (available < quantity || "INACTIVE".equalsIgnoreCase(itemStatus)) {
                        throw new IllegalStateException("insufficient-stock");
                    }
                    int after = available - quantity;
                    String stockStatus = after <= 0 ? "OUT_OF_STOCK"
                            : (total > 0 && after * 100L <= total * 20L ? "LOW_STOCK" : "AVAILABLE");
                    String previousStockStatus = available <= 0 ? "OUT_OF_STOCK"
                            : (total > 0 && available * 100L <= total * 20L ? "LOW_STOCK" : "AVAILABLE");
                    if ("INACTIVE".equalsIgnoreCase(itemStatus)) {
                        previousStockStatus = "INACTIVE";
                    }
                    InventoryStockAlertUtil.notifyIfBecameLow(
                            con, itemId, itemName, previousStockStatus,
                            stockStatus, after, unit);
                    try (PreparedStatement ps = con.prepareStatement("""
                            UPDATE inventory_items SET available_quantity = ?, status = ? WHERE id = ?
                            """)) {
                        ps.setInt(1, after);
                        ps.setString(2, stockStatus);
                        ps.setInt(3, itemId);
                        ps.executeUpdate();
                    }
                    try (PreparedStatement ps = con.prepareStatement("""
                            INSERT INTO inventory_transactions
                            (item_id, request_id, user_id, transaction_type, quantity,
                             stock_before, stock_after, remarks, performed_by)
                            VALUES (?, ?, ?, 'STOCK_OUT', ?, ?, ?, ?, ?)
                            """)) {
                        ps.setInt(1, itemId);
                        ps.setInt(2, requestId);
                        ps.setInt(3, userId);
                        ps.setInt(4, quantity);
                        ps.setInt(5, available);
                        ps.setInt(6, after);
                        ps.setString(7, remarks.isBlank() ? purpose : remarks);
                        ps.setInt(8, reviewerId);
                        ps.executeUpdate();
                    }
                }

                try (PreparedStatement ps = con.prepareStatement("""
                        UPDATE inventory_requests
                        SET status = ?, remarks = ?, reviewed_by = ?, reviewed_at = NOW()
                        WHERE id = ? AND status = 'PENDING'
                        """)) {
                    ps.setString(1, nextStatus);
                    ps.setString(2, remarks);
                    ps.setInt(3, reviewerId);
                    ps.setInt(4, requestId);
                    if (ps.executeUpdate() != 1) throw new IllegalStateException("not-pending");
                }
                ActivityLogUtil.log(con, request,
                        "APPROVED".equals(nextStatus) ? "APPROVE_INVENTORY_REQUEST" : "REJECT_INVENTORY_REQUEST",
                        "Permohonan inventori #" + requestId + " " + nextStatus.toLowerCase() + ".",
                        "INVENTORY_REQUEST", requestId);
                con.commit();
            } catch (IllegalStateException e) {
                con.rollback();
                String error = "insufficient-stock".equals(e.getMessage()) ? "stock" : "stale";
                response.sendRedirect(request.getContextPath() + "/inventory-request-admin?error=" + error);
                return;
            } catch (SQLException e) {
                con.rollback();
                throw e;
            }
        } catch (SQLException e) {
            throw new ServletException("Tidak dapat memproses permohonan inventori.", e);
        }
        response.sendRedirect(request.getContextPath() + "/inventory-request-admin?success=" + action);
    }
}
