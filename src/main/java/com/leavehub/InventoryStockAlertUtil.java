package com.leavehub;

import java.sql.Connection;
import java.sql.SQLException;

public final class InventoryStockAlertUtil {
    private InventoryStockAlertUtil() {
    }

    public static void notifyIfBecameLow(
            Connection con,
            int itemId,
            String itemName,
            String previousStatus,
            String newStatus,
            int availableQuantity,
            String unit) throws SQLException {
        if (!"LOW_STOCK".equalsIgnoreCase(newStatus)
                || "LOW_STOCK".equalsIgnoreCase(previousStatus)) {
            return;
        }

        String safeName = itemName == null || itemName.isBlank()
                ? "Item inventori"
                : itemName.trim();
        String safeUnit = unit == null || unit.isBlank()
                ? "unit"
                : unit.trim();
        String message = safeName + " kini mempunyai baki stok rendah: "
                + availableQuantity + " " + safeUnit + ". Sila semak dan tambah stok jika perlu.";

        NotificationUtil.createForRole(
                con,
                "HR",
                null,
                "LOW_INVENTORY_STOCK",
                "Amaran Stok Inventori Rendah",
                message,
                "INVENTORY_LOW_STOCK",
                itemId);
    }
}
