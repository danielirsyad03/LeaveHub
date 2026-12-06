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

@WebServlet("/inventory-requests")
public class InventoryRequestsServlet extends HttpServlet {

    private static final long serialVersionUID = 1L;

    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response)
            throws ServletException, IOException {
        HttpSession session = request.getSession(false);
        if (session == null || session.getAttribute("userId") == null) {
            response.sendRedirect(request.getContextPath() + "/");
            return;
        }

        int userId;
        try {
            userId = Integer.parseInt(String.valueOf(session.getAttribute("userId")));
        } catch (NumberFormatException e) {
            session.invalidate();
            response.sendRedirect(request.getContextPath() + "/");
            return;
        }

        List<Map<String, Object>> records = new ArrayList<>();
        String sql = """
                SELECT r.id, r.item_id, r.quantity, r.purpose, r.status,
                       r.remarks, r.requested_at, i.item_code, i.item_name,
                       i.brand, i.size, i.color, i.category, i.item_type, i.unit
                FROM inventory_requests r
                INNER JOIN inventory_items i ON i.id = r.item_id
                WHERE r.user_id = ?
                ORDER BY r.requested_at DESC, r.id DESC
                """;

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, userId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Map<String, Object> row = new HashMap<>();
                    row.put("id", rs.getInt("id"));
                    row.put("item_id", rs.getInt("item_id"));
                    row.put("quantity", rs.getInt("quantity"));
                    row.put("purpose", rs.getString("purpose"));
                    row.put("status", rs.getString("status"));
                    row.put("remarks", rs.getString("remarks"));
                    row.put("requested_at", rs.getTimestamp("requested_at"));
                    row.put("item_code", rs.getString("item_code"));
                    row.put("item_name", rs.getString("item_name"));
                    row.put("brand", rs.getString("brand"));
                    row.put("size", rs.getString("size"));
                    row.put("color", rs.getString("color"));
                    row.put("category", rs.getString("category"));
                    row.put("item_type", rs.getString("item_type"));
                    String unit = rs.getString("unit");
                    row.put("unit", unit == null || unit.isBlank() ? "Unit" : unit);
                    records.add(row);
                }
            }
        } catch (SQLException e) {
            throw new ServletException("Tidak dapat memuatkan rekod pengambilan inventori.", e);
        }

        request.setAttribute("requests", records);
        request.setAttribute("pageTitle", "Rekod Pengambilan Inventori Saya");
        request.getRequestDispatcher("/inventory-requests.jsp").forward(request, response);
    }
}
