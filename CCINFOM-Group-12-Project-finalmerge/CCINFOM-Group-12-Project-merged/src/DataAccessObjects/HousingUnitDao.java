package DataAccessObjects;

import java.math.BigDecimal;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

public class HousingUnitDao {

    /** One housing unit, as the edit window uses it. */
    public static class Unit {
        public String unitNo, projCode, address, brgyCode, typeCode, statCode;
        public BigDecimal floorArea;
        public int capacity;
        public LocalDate recDate;
    }

    private final Connection con;

    public HousingUnitDao(Connection con) {
        this.con = con;
    }

    // ---- dropdown choices: {code, name} ----

    public List<String[]> projects() throws SQLException {
        return pairs("SELECT projcode, projname FROM projects ORDER BY projname");
    }

    public List<String[]> barangays() throws SQLException {
        return pairs("SELECT brgycode, brgyname FROM barangays ORDER BY brgyname");
    }

    /** {projcode, brgycode} for every project: a unit's barangay is its project's. */
    public List<String[]> projectBarangays() throws SQLException {
        return pairs("SELECT projcode, brgycode FROM projects");
    }

    public List<String[]> unitTypes() throws SQLException {
        return pairs("SELECT typecode, typename FROM unittypes WHERE active = 1 ORDER BY typename");
    }

    /** States that can be chosen by hand. */
    public List<String[]> unitStates() throws SQLException {
        return pairs("SELECT statcode, statname FROM unitstats "
                + "WHERE active = 1 AND statcode IN ('AVL','MNT','RET') ORDER BY statname");
    }

    public List<String[]> allocationStates() throws SQLException {
        return pairs("SELECT statcode, statname FROM allocstats ORDER BY statname");
    }

    // ---- units ----

    public List<Object[]> searchUnits(String unitNo, String project, String barangay,
                                      String type, Integer minCapacity, String state) throws SQLException {
        return rows("CALL sp_unit_search(?, ?, ?, ?, ?, ?)",
                unitNo, project, barangay, type, minCapacity, state);
    }

    /** Null if the unit no longer exists. */
    public Unit readUnit(String unitNo) throws SQLException {
        try (PreparedStatement ps = prepare("CALL sp_unit_read(?)", unitNo)) {
            ps.execute();
            try (ResultSet rs = ps.getResultSet()) {
                if (!rs.next()) {
                    return null;
                }
                Unit u = new Unit();
                u.unitNo = rs.getString("unit_no");
                u.projCode = rs.getString("projcode");
                u.address = rs.getString("address");
                u.brgyCode = rs.getString("brgycode");
                u.typeCode = rs.getString("typecode");
                u.floorArea = rs.getBigDecimal("floorar");
                u.capacity = rs.getInt("capacity");
                u.statCode = rs.getString("statcode");
                u.recDate = LocalDate.parse(rs.getString("recdate"));
                return u;
            }
        }
    }

    public List<Object[]> readUnitHistory(String unitNo) throws SQLException {
        try (PreparedStatement ps = prepare("CALL sp_unit_read(?)", unitNo)) {
            ps.execute();
            if (!ps.getMoreResults()) {
                return new ArrayList<>();
            }
            try (ResultSet rs = ps.getResultSet()) {
                return read(rs);
            }
        }
    }

    /** The unit's barangay comes from its project, so it is not sent. */
    public void createUnit(Unit u) throws SQLException {
        run("CALL sp_unit_create(?, ?, ?, ?, ?, ?, ?, ?)",
                u.unitNo, u.projCode, u.address, u.typeCode,
                u.floorArea, u.capacity, text(u.recDate), u.statCode);
    }

    public void updateUnit(Unit old, Unit u) throws SQLException {
        run("CALL sp_unit_update(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)",
                old.unitNo,
                u.projCode, u.address, u.typeCode, u.floorArea,
                u.capacity, text(u.recDate), u.statCode,
                old.projCode, old.address, old.typeCode, old.floorArea,
                old.capacity, text(old.recDate), old.statCode);
    }

    public void deleteUnit(String unitNo) throws SQLException {
        run("CALL sp_unit_delete(?)", unitNo);
    }

    // ---- allocations ----

    public List<Object[]> searchAllocations(String allocNo, String appNo, String hhNo,
                                            String unitNo, LocalDate from, LocalDate to, String state) throws SQLException {
        return rows("CALL sp_alloc_search(?, ?, ?, ?, ?, ?, ?)",
                allocNo, appNo, hhNo, unitNo, text(from), text(to), state);
    }

    public List<Object[]> eligibleApplications() throws SQLException {
        return rows("CALL sp_alloc_eligible_apps()");
    }

    public List<Object[]> eligibleUnits(String appNo) throws SQLException {
        return rows("CALL sp_alloc_eligible_units(?)", appNo);
    }

    public void reserve(String allocNo, String appNo, String unitNo, LocalDate date,
                        String remarks) throws SQLException {
        run("CALL sp_alloc_reserve(?, ?, ?, ?, ?)", allocNo, appNo, unitNo, text(date), remarks);
    }

    public void moveIn(String allocNo, LocalDate date, String remarks) throws SQLException {
        run("CALL sp_alloc_movein(?, ?, ?)", allocNo, text(date), remarks);
    }

    public void endOccupancy(String allocNo, LocalDate date, String remarks) throws SQLException {
        run("CALL sp_alloc_end(?, ?, ?)", allocNo, text(date), remarks);
    }

    public void cancelReservation(String allocNo, LocalDate date, String remarks)
            throws SQLException {
        run("CALL sp_alloc_cancel(?, ?, ?)", allocNo, text(date), remarks);
    }

    public void correctAllocation(String allocNo, LocalDate oldAllocDate, LocalDate oldMoveIn,
                                  LocalDate newAllocDate, LocalDate newMoveIn, String remarks) throws SQLException {
        // the procedure replaces the remarks, so keep the saved ones when none are typed
        if (remarks == null) {
            try (PreparedStatement ps = prepare("CALL sp_alloc_read(?)", allocNo);
                 ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    remarks = rs.getString("remarks");
                }
            }
        }
        run("CALL sp_alloc_correct(?, ?, ?, ?, ?, ?)", allocNo, text(oldAllocDate),
                text(oldMoveIn), text(newAllocDate), text(newMoveIn), remarks);
    }

    public void deleteErroneousAllocation(String allocNo, boolean confirmed) throws SQLException {
        run("CALL sp_alloc_delete_erroneous(?, ?)", allocNo, confirmed);
    }

    // ---- Report 2 ----

    public List<Object[]> report2(LocalDate from, LocalDate to, String unitNo, String project,
                                  String type, String state, int minimum) throws SQLException {
        return rows("CALL sp_report2_unit_allocation_activity(?, ?, ?, ?, ?, ?, ?)",
                text(from), text(to), unitNo, project, type, state, minimum);
    }

    /** The message shown to the user for a database error. */
    public static String userMessage(SQLException e) {
        switch (e.getErrorCode()) {
            case 1370, 1142:
                return "Your database account is not allowed to do this.\n"
                        + "Only a supervisor can delete records.";
            case 1213:
                return "Another user was saving at the same time. Please try again.";
            case 1452:
                return "A selected code is not recognized. Reload the window and choose again.";
            case 3819:
                if (String.valueOf(e.getMessage()).contains("_ref_format")) {
                    return "The reference number is not in the required format.\n"
                         + "Households HH-00001, applications HA-2026-00001, units HU-00001,\n"
                         + "allocations AL-2026-00001, releases RL-2026-000001 (capital letters).";
                }
                return "A value breaks a database rule (check sizes, areas and dates).\n"
                        + e.getMessage();
            default:
                return e.getMessage();
        }
    }

    // ---- helpers ----

    private PreparedStatement prepare(String sql, Object... values) throws SQLException {
        PreparedStatement ps = con.prepareStatement(sql);
        for (int i = 0; i < values.length; i++) {
            ps.setObject(i + 1, values[i]);
        }
        return ps;
    }

    private void run(String sql, Object... values) throws SQLException {
        try (PreparedStatement ps = prepare(sql, values)) {
            ps.execute();
        }
    }

    private List<Object[]> rows(String sql, Object... values) throws SQLException {
        try (PreparedStatement ps = prepare(sql, values);
             ResultSet rs = ps.executeQuery()) {
            return read(rs);
        }
    }

    private List<String[]> pairs(String sql) throws SQLException {
        List<String[]> out = new ArrayList<>();
        for (Object[] r : rows(sql)) {
            out.add(new String[] {String.valueOf(r[0]), String.valueOf(r[1])});
        }
        return out;
    }

    private static List<Object[]> read(ResultSet rs) throws SQLException {
        List<Object[]> out = new ArrayList<>();
        int columns = rs.getMetaData().getColumnCount();
        while (rs.next()) {
            Object[] row = new Object[columns];
            for (int i = 0; i < columns; i++) {
                row[i] = rs.getObject(i + 1);
            }
            out.add(row);
        }
        return out;
    }

    private static String text(LocalDate date) {
        return date == null ? null : date.toString();
    }
}
