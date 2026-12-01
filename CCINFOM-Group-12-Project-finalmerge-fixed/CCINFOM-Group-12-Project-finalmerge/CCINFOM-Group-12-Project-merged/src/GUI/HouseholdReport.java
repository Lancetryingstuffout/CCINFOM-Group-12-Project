package GUI;

import DataAccessObjects.HouseholdDao;
import DataAccessObjects.HouseholdDao.Participation;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.List;

/** Report 1: Household Application Participation. Owner: Member 1. */
public class HouseholdReport {
    public static final String TITLE = "Household Application Participation";
    public static final String OWNER = "Member 1 - Bago, Lance";

    private final HouseholdDao dao;

    public HouseholdReport(HouseholdDao dao) {
        this.dao = dao;
    }

    /** The heading text and the rows of one generated report. */
    public record Result(String header, List<Participation> rows) {
    }

    public List<String[]> findBarangays() throws SQLException {
        return dao.barangays();
    }

    /**
     * Checks the inputs, then runs the report.
     * brgyCode and stream are null when "(any)" is selected.
     * Throws IllegalArgumentException with a message for the user.
     */
    public Result generate(String startText, String endText, String hhText,
            String lastText, String brgyCode, String barangayLabel, String stream, String minimumText)
            throws SQLException {
        LocalDate start = parseDate(startText, "Start date");
        LocalDate end = parseDate(endText, "End date");
        if (start.isAfter(end)) {
            throw new IllegalArgumentException(
                    "Start date cannot be later than the end date.");
        }

        String minimumClean = minimumText.trim();
        if (!minimumClean.matches("\\d{1,9}")) {
            throw new IllegalArgumentException(
                    "Minimum application count must be a whole number, 0 or more.");
        }
        int minimum = Integer.parseInt(minimumClean);

        String hhNo = blankToNull(hhText);
        String lastName = blankToNull(lastText);
        if (hhNo != null && hhNo.length() > 16) {
            throw new IllegalArgumentException("Household reference is limited to 16 characters.");
        }
        if (lastName != null && lastName.length() > 80) {
            throw new IllegalArgumentException("Family name is limited to 80 characters.");
        }

        List<Participation> rows = dao.findParticipation(start, end, hhNo,
                lastName, brgyCode, stream, minimum);

        String header = TITLE
                + "\nOwner: " + OWNER
                + "\nDates: " + start + " to " + end + " (inclusive)"
                + "\nDate basis: application date; households registered on or before "
                + end
                + "\nHousehold: " + orAll(hhNo)
                + "   |   Family name contains: " + orAll(lastName)
                + "\nCurrent barangay: " + (brgyCode == null ? "All" : barangayLabel)
                + "   |   Assistance type: " + orAll(stream)
                + "\nMinimum application count: " + minimum
                + "\nNames and barangays shown are the current household records.";

        return new Result(header, rows);
    }

    private LocalDate parseDate(String text, String name) {
        try {
            return LocalDate.parse(text.trim());
        } catch (DateTimeParseException ex) {
            throw new IllegalArgumentException(
                    name + " is required as a real date written as YYYY-MM-DD.");
        }
    }

    private String blankToNull(String text) {
        return text.isBlank() ? null : text.trim();
    }

    private String orAll(String value) {
        return value == null ? "All" : value;
    }
}
