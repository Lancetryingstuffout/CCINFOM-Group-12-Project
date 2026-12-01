package DataAccessObjects;

import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.time.LocalDate;
import java.math.BigDecimal;
import java.util.ArrayList;
import java.util.List;

/**
 * Member 1 database access: households and Report 1.
 * The queries are in the stored procedures of the SQL script.
 */
public class HouseholdDao {

    /** One household's saved values. income, incomeDate and phone can be null. */
    public record Household(String hhNo, String repLast, String repFirst, String address,
                            String brgyCode, String brgyName, int size, BigDecimal income,
                            LocalDate incomeDate, String phone, LocalDate regDate) {
    }

    /** One application of a household, shown in the details window. */
    public record Application(String appNo, LocalDate appDate,
                              String aidType, String status, LocalDate decisionDate) {
    }

    /** One household together with its applications. */
    public record Details(Household household, List<Application> applications) {
    }

    /** One row of Report 1. */
    public record Participation(String hhNo, String repLast, String repFirst,
                                String brgyCode, String brgyName, int applicationCount, int streamCount) {
    }

    private final Connection con;

    public HouseholdDao(Connection con) {
        this.con = con;
    }

    /** List and search. A blank keyword returns every household. */
    public List<Household> search(String keyword) throws SQLException {
        List<Household> households = new ArrayList<>();
        // try-with-resources closes everything automatically
        try (PreparedStatement ps = con.prepareStatement("CALL sp_household_search(?)")) {
            ps.setString(1, keyword);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    households.add(readHousehold(rs));
                }
            }
        }
        return households;
    }

    /** One household and its applications. Returns null if it no longer exists. */
    public Details read(String hhNo) throws SQLException {
        try (PreparedStatement ps = con.prepareStatement("CALL sp_household_read(?)")) {
            ps.setString(1, hhNo);
            ps.execute(); // this procedure returns two result sets

            Household household;
            try (ResultSet rs = ps.getResultSet()) {
                household = rs.next() ? readHousehold(rs) : null;
            }

            List<Application> applications = new ArrayList<>();
            if (ps.getMoreResults()) {
                try (ResultSet rs = ps.getResultSet()) {
                    while (rs.next()) {
                        applications.add(new Application(
                                rs.getString("app_no"),
                                rs.getObject("appdate", LocalDate.class),
                                rs.getString("aidtype"),
                                rs.getString("statname"),
                                rs.getObject("decdate", LocalDate.class)));
                    }
                }
            }
            return household == null ? null : new Details(household, applications);
        }
    }

    /** {code, "code - name"} rows for the barangay dropdowns. */
    public List<String[]> barangays() throws SQLException {
        String sql = "SELECT brgycode, brgyname FROM barangays ORDER BY brgycode";
        List<String[]> rows = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                String code = rs.getString("brgycode");
                rows.add(new String[] {code, code + " - " + rs.getString("brgyname")});
            }
        }
        return rows;
    }

    /** Households with the same full name, address, or phone. */
    public List<String> findPossibleMatches(Household h) throws SQLException {
        List<String> matches = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement("CALL sp_household_matches(?, ?, ?, ?)")) {
            ps.setString(1, h.repLast());
            ps.setString(2, h.repFirst());
            ps.setString(3, h.address());
            ps.setString(4, h.phone());
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    matches.add(rs.getString("hh_no") + ": " + rs.getString("rep_last")
                            + ", " + rs.getString("rep_frst")
                            + " (" + rs.getString("address") + ")");
                }
            }
        }
        return matches;
    }

    /** confirmedNew is true after staff reviewed the possible matches. */
    public void create(Household h, boolean confirmedNew) throws SQLException {
        try (PreparedStatement ps = con.prepareStatement(
                "CALL sp_household_create(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")) {
            ps.setString(1, h.hhNo());
            setProfile(ps, 2, h); // parameters 2 to 9
            ps.setString(10, toText(h.regDate()));
            ps.setBoolean(11, confirmedNew);
            ps.execute();
        }
    }

    /**
     * The old values are sent too, so the database refuses the save if
     * someone else changed the household after the form was opened.
     */
    public void update(Household old, Household changed) throws SQLException {
        try (PreparedStatement ps = con.prepareStatement("CALL sp_household_update("
                + "?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)")) {
            ps.setString(1, old.hhNo());
            setProfile(ps, 2, changed); // new values: 2 to 9
            setProfile(ps, 10, old);    // old values: 10 to 17
            ps.execute();
        }
    }

    /** Call only after the user confirmed the registration was entered in error. */
    public void delete(String hhNo) throws SQLException {
        try (PreparedStatement ps = con.prepareStatement("CALL sp_household_delete(?, ?)")) {
            ps.setString(1, hhNo);
            ps.setBoolean(2, true);
            ps.execute();
        }
    }

    /** Report 1. A null filter means "no restriction". */
    public List<Participation> findParticipation(LocalDate start, LocalDate end,
                                                 String hhNo, String lastName, String brgyCode, String stream,
                                                 int minimum) throws SQLException {
        List<Participation> rows = new ArrayList<>();
        try (PreparedStatement ps = con.prepareStatement(
                "CALL sp_report1_household_participation(?, ?, ?, ?, ?, ?, ?)")) {
            ps.setString(1, toText(start));
            ps.setString(2, toText(end));
            ps.setString(3, hhNo);
            ps.setString(4, lastName);
            ps.setString(5, brgyCode);
            ps.setString(6, stream);
            ps.setInt(7, minimum);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    rows.add(new Participation(
                            rs.getString("hh_no"),
                            rs.getString("rep_last"),
                            rs.getString("rep_frst"),
                            rs.getString("brgycode"),
                            rs.getString("brgyname"),
                            rs.getInt("application_count"),
                            rs.getInt("stream_count")));
                }
            }
        }
        return rows;
    }

    /** Fills the eight editable values, starting at parameter number "first". */
    private void setProfile(PreparedStatement ps, int first, Household h) throws SQLException {
        ps.setString(first, h.repLast());
        ps.setString(first + 1, h.repFirst());
        ps.setString(first + 2, h.address());
        ps.setString(first + 3, h.brgyCode());
        ps.setInt(first + 4, h.size());
        ps.setBigDecimal(first + 5, h.income());
        ps.setString(first + 6, toText(h.incomeDate()));
        ps.setString(first + 7, h.phone());
    }

    /** Dates are sent as YYYY-MM-DD text, which MySQL reads as a DATE. */
    private String toText(LocalDate date) {
        return date == null ? null : date.toString();
    }

    /** Turns the current database row into a Household. */
    private Household readHousehold(ResultSet rs) throws SQLException {
        return new Household(
                rs.getString("hh_no"),
                rs.getString("rep_last"),
                rs.getString("rep_frst"),
                rs.getString("address"),
                rs.getString("brgycode"),
                rs.getString("brgyname"),
                rs.getInt("hhsize"),
                rs.getBigDecimal("income"),                // may be null
                rs.getObject("incdate", LocalDate.class),  // may be null
                rs.getString("phone"),                     // may be null
                rs.getObject("regdate", LocalDate.class));
    }
}
