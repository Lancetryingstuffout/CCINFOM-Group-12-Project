package DataAccessObjects;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.util.ArrayList;
import java.util.List;

/**
 * Shared labels: barangay, project and item names are stored once and used by many records.
 * Correcting a name here fixes it everywhere; codes never change.
 */
public class LabelDao {

    private final Connection con;

    public LabelDao(Connection con) {
        this.con = con;
    }

    // ---- listings (last column is how many records use the code) ----

    public List<Object[]> barangays() throws SQLException {
        return rows("SELECT b.brgycode, b.brgyname, "
                + "(SELECT COUNT(*) FROM households h WHERE h.brgycode = b.brgycode), "
                + "(SELECT COUNT(*) FROM applications a WHERE a.brgycode = b.brgycode), "
                + "(SELECT COUNT(*) FROM projects p WHERE p.brgycode = b.brgycode) "
                + "FROM barangays b ORDER BY b.brgycode", 5);
    }

    public List<Object[]> projects() throws SQLException {
        return rows("SELECT p.projcode, p.projname, CONCAT(b.brgycode, ' - ', b.brgyname), "
                + "(SELECT COUNT(*) FROM housingunits u WHERE u.projcode = p.projcode) "
                + "FROM projects p JOIN barangays b ON b.brgycode = p.brgycode "
                + "ORDER BY p.projcode", 4);
    }

    public List<Object[]> items() throws SQLException {
        return rows("SELECT i.itemcode, i.itemname, i.measure, "
                + "(SELECT COUNT(*) FROM inkindreleases k WHERE k.itemcode = i.itemcode) "
                + "FROM items i ORDER BY i.itemcode", 4);
    }

    // ---- corrections ----

    public void renameBarangay(String code, String oldName, String newName) throws SQLException {
        call("CALL sp_barangay_rename(?, ?, ?)", code, oldName, newName);
    }

    public void renameProject(String code, String oldName, String newName) throws SQLException {
        call("CALL sp_project_rename(?, ?, ?)", code, oldName, newName);
    }

    public void renameItem(String code, String oldName, String newName) throws SQLException {
        call("CALL sp_item_rename(?, ?, ?)", code, oldName, newName);
    }

    // ---- helpers ----

    private void call(String sql, String code, String oldName, String newName) throws SQLException {
        try (PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, code);
            ps.setString(2, oldName);
            ps.setString(3, newName);
            ps.execute();
        }
    }

    private List<Object[]> rows(String sql, int columns) throws SQLException {
        List<Object[]> list = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Object[] row = new Object[columns];
                for (int i = 0; i < columns; i++) row[i] = rs.getObject(i + 1);
                list.add(row);
            }
        }
        return list;
    }
}
