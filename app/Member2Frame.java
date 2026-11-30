package Views;

import DataAccessObjects.DBConnection;
import DataAccessObjects.HousingUnitDao;

import javax.swing.*;
import java.awt.*;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.sql.Connection;


public class Member2Frame extends JFrame {

    private final Connection con;

    public Member2Frame(Connection con) throws Exception {
        super("Housing and Amelioration Program - Housing Units and Allocations");
        this.con = con;
        HousingUnitDao dao = new HousingUnitDao(con);

        HousingUnitPanel units = new HousingUnitPanel(dao);
        AllocationPanel allocations = new AllocationPanel(dao, units::refresh);   // allocation changes reload units
        Report2Panel report = new Report2Panel(dao);

        JTabbedPane tabs = new JTabbedPane();
        tabs.addTab("Housing Units", units);
        tabs.addTab("Allocations", allocations);
        tabs.addTab("Report 2: Unit Allocation Activity", report);
        tabs.addChangeListener(e -> {                 // always show fresh data when switching tabs
            if (tabs.getSelectedComponent() == units) units.refresh();
            if (tabs.getSelectedComponent() == allocations) allocations.refresh();
        });
        setContentPane(tabs);

        setDefaultCloseOperation(DISPOSE_ON_CLOSE);
        addWindowListener(new WindowAdapter() {
            @Override public void windowClosed(WindowEvent e) {
                try { con.close(); } catch (Exception ignored) { }
            }
        });
        setSize(new Dimension(1200, 650));
        setLocationRelativeTo(null);
    }

    /** Connects and shows the window; shows a message if the database can't be reached. */
    public static void open() {
        SwingUtilities.invokeLater(() -> {
            try {
                new Member2Frame(DBConnection.getConnection()).setVisible(true);
            } catch (Exception ex) {
                JOptionPane.showMessageDialog(null,
                        "Could not open the database:\n" + ex.getMessage()
                      + "\n\nCheck that MySQL is running and the settings in DBConnection.java.",
                        "Connection problem", JOptionPane.ERROR_MESSAGE);
            }
        });
    }

    public static void main(String[] args) {
        open();
    }
}
