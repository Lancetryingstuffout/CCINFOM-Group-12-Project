package DataAccessObjects;

import javax.swing.*;
import java.awt.*;
import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;

/**
 * Database connection settings.
 *
 * No username or password is stored in the code. The user logs in once when
 * the app starts, with their own MySQL account. What that account may do comes
 * from its database role (see the ROLES section of the SQL script):
 *   g12_staff       view, add, edit, and run everyday actions
 *   g12_supervisor  everything staff can do, plus the delete actions
 */
public class DBConnection {
    private static final String URL = "jdbc:mysql://localhost:3306/G12_houseaid";

    private static String user;        // set by login()
    private static String password;

    /**
     * Shows the login window until a working account is entered.
     * Returns false if the user cancels.
     */
    public static boolean login(Component parent) {
        JTextField userField = new JTextField(user == null ? "" : user, 16);
        JPasswordField passField = new JPasswordField(16);
        JPanel form = new JPanel(new GridLayout(0, 1, 4, 4));
        form.add(new JLabel("MySQL username"));
        form.add(userField);
        form.add(new JLabel("Password"));
        form.add(passField);

        while (true) {
            passField.setText("");
            int choice = JOptionPane.showConfirmDialog(parent, form,
                    "Log in - Housing and Amelioration Program", JOptionPane.OK_CANCEL_OPTION,
                    JOptionPane.PLAIN_MESSAGE);
            if (choice != JOptionPane.OK_OPTION) return false;

            String u = userField.getText().trim();
            String p = new String(passField.getPassword());
            try (Connection test = DriverManager.getConnection(URL, u, p)) {
                user = u;
                password = p;
                return true;
            } catch (SQLException e) {
                String why = (e.getErrorCode() == 1045)
                        ? "Wrong username or password."
                        : (e.getErrorCode() == 1044 || e.getErrorCode() == 1049)
                            ? "This account cannot open the G12_houseaid database."
                            : e.getMessage();
                JOptionPane.showMessageDialog(parent, "Login failed: " + why,
                        "Log in", JOptionPane.ERROR_MESSAGE);
            }
        }
    }

    /** The logged-in username, or null before login. */
    public static String currentUser() { return user; }

    /** "Supervisor", "Staff", or "Full access" (e.g. root), for showing in the menu. */
    public static String currentRole() {
        try (Connection c = getConnection(); Statement s = c.createStatement();
             ResultSet rs = s.executeQuery("SELECT CURRENT_ROLE()")) {
            String role = rs.next() ? String.valueOf(rs.getString(1)) : "";
            if (role.contains("g12_supervisor")) return "Supervisor";
            if (role.contains("g12_staff")) return "Staff";
            return "Full access";
        } catch (SQLException e) {
            return "unknown";
        }
    }

    /** Opens a connection as the logged-in user (asks to log in first if needed). */
    public static Connection getConnection() throws SQLException {
        if (user == null && !login(null)) {
            throw new SQLException("You are not logged in.");
        }
        return DriverManager.getConnection(URL, user, password);
    }
}
