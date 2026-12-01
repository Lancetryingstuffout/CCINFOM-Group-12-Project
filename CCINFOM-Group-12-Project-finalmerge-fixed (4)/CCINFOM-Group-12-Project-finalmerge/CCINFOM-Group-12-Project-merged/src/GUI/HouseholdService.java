package GUI;

import DataAccessObjects.HouseholdDao;
import DataAccessObjects.HouseholdDao.Details;
import DataAccessObjects.HouseholdDao.Household;
import java.math.BigDecimal;
import java.sql.SQLException;
import java.time.LocalDate;
import java.time.format.DateTimeParseException;
import java.util.List;

/**
 * Household input checks. The screens talk to this class, and it talks to
 * the DAO. The database procedures check the same rules again when saving.
 */
public class HouseholdService {
    private final HouseholdDao dao;

    public HouseholdService(HouseholdDao dao) {
        this.dao = dao;
    }

    /** The text typed in the form, before it is checked. */
    public record Input(String hhNo, String last, String first, String address,
            String brgyCode, String size, String income, String incomeDate,
            String phone, String regDate) {
    }

    public List<Household> search(String keyword) throws SQLException {
        if (keyword.trim().length() > 200) {
            throw new IllegalArgumentException("Search text is limited to 200 characters.");
        }
        return dao.search(keyword.trim());
    }

    /** Returns null if the household no longer exists. */
    public Details findDetails(String hhNo) throws SQLException {
        return dao.read(hhNo);
    }

    public List<String[]> findBarangays() throws SQLException {
        return dao.barangays();
    }

    public List<String> findPossibleMatches(Household h) throws SQLException {
        return dao.findPossibleMatches(h);
    }

    public void add(Household h, boolean confirmedNew) throws SQLException {
        dao.create(h, confirmedNew);
    }

    public void update(Household old, Household changed) throws SQLException {
        dao.update(old, changed);
    }

    public void delete(String hhNo) throws SQLException {
        dao.delete(hhNo);
    }

    /**
     * Checks the form input and builds a Household.
     * Pass original = null when adding.
     * Throws IllegalArgumentException with a message for the user.
     */
    public Household validate(Input in, Household original) {
        String hhNo = original == null
                ? required(in.hhNo(), "Reference", 16) : original.hhNo();
        String last = required(in.last(), "Family name", 80);
        String first = required(in.first(), "Given name", 100);
        String address = required(in.address(), "Address", 200);

        if (in.brgyCode() == null) {
            throw new IllegalArgumentException("Choose a barangay.");
        }

        int size;
        try {
            size = Integer.parseInt(in.size().trim());
        } catch (NumberFormatException ex) {
            throw new IllegalArgumentException("Household size must be a whole number.");
        }
        if (size < 1 || size > 32767) {
            throw new IllegalArgumentException("Household size must be from 1 to 32767.");
        }

        // Income and its date go together. Blank means unknown; 0 is a real value.
        String incomeText = in.income().trim();
        String dateText = in.incomeDate().trim();
        BigDecimal income = null;
        LocalDate incomeDate = null;
        if (incomeText.isEmpty()) {
            if (!dateText.isEmpty()) {
                throw new IllegalArgumentException(
                        "Remove the income date, or enter the income.");
            }
        } else {
            if (!incomeText.matches("\\d{1,10}(\\.\\d{1,2})?")) {
                throw new IllegalArgumentException("Income must be 0 or more, "
                        + "without commas, with up to 2 decimal places.");
            }
            income = new BigDecimal(incomeText);
            incomeDate = pastOrToday(dateText, "Income date");
        }

        String phone = in.phone().trim();
        if (phone.length() > 30) {
            throw new IllegalArgumentException("Phone is limited to 30 characters.");
        }

        LocalDate regDate = original == null
                ? pastOrToday(in.regDate().trim(), "Registration date")
                : original.regDate();

        // the barangay name is not saved here: the database looks it up from the code
        return new Household(hhNo, last, first, address, in.brgyCode(),
                null, size, income, incomeDate,
                phone.isEmpty() ? null : phone, regDate);
    }

    private String required(String value, String name, int maxLength) {
        String text = value.trim();
        if (text.isEmpty()) {
            throw new IllegalArgumentException(name + " is required.");
        }
        if (text.length() > maxLength) {
            throw new IllegalArgumentException(
                    name + " is limited to " + maxLength + " characters.");
        }
        return text;
    }

    private LocalDate pastOrToday(String text, String name) {
        LocalDate date;
        try {
            date = LocalDate.parse(text);
        } catch (DateTimeParseException ex) {
            throw new IllegalArgumentException(
                    name + " must be a real date written as YYYY-MM-DD.");
        }
        if (date.isAfter(LocalDate.now())) {
            throw new IllegalArgumentException(name + " cannot be in the future.");
        }
        return date;
    }
}
