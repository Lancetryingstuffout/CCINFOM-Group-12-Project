package GUI;

import DataAccessObjects.DBConnection;
import DataAccessObjects.HouseholdDao;

import javax.swing.*;
import java.awt.*;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.sql.Connection;

/** Member 1's window: households and Report 1. */
public class Member1Frame extends JFrame {

    public Member1Frame(Connection con) throws Exception {
        super("Housing and Amelioration Program - Households");
        HouseholdDao dao = new HouseholdDao(con);

        HouseholdPanel households = new HouseholdPanel(dao);
        HouseholdReportPanel report = new HouseholdReportPanel(dao);

        JTabbedPane tabs = new JTabbedPane();
        tabs.addTab("Households", households);
        tabs.addTab("Report 1: Household Participation", report);
        tabs.addChangeListener(e -> {                 // fresh data when switching back
            if (tabs.getSelectedComponent() == households) households.refresh();
        });
        setContentPane(tabs);

        setDefaultCloseOperation(DISPOSE_ON_CLOSE);   // closes this window only
        addWindowListener(new WindowAdapter() {
            @Override public void windowClosed(WindowEvent e) {
                try { con.close(); } catch (Exception ignored) { }
            }
        });
        setSize(new Dimension(1200, 650));
        setLocationRelativeTo(null);
    }

    /** Connects and shows the window; called by the main menu. */
    public static void open() {
        SwingUtilities.invokeLater(() -> {
            try {
                new Member1Frame(DBConnection.getConnection()).setVisible(true);
            } catch (Exception ex) {
                JOptionPane.showMessageDialog(null,
                        "Could not open the database:\n" + ex.getMessage()
                      + "\n\nCheck that MySQL is running and the settings in DBConnection.java.",
                        "Connection problem", JOptionPane.ERROR_MESSAGE);
            }
        });
    }

    /** Lets you test this part on its own. */
    public static void main(String[] args) {
        open();
    }
}
