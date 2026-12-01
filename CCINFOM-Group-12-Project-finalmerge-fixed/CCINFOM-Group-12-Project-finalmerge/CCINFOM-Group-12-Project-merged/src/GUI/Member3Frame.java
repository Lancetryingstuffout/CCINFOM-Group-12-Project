package GUI;

import DataAccessObjects.ApplicationDao;
import DataAccessObjects.DBConnection;

import javax.swing.*;
import java.awt.*;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.sql.Connection;

/** Member 3's window: applications and Report 3. */
public class Member3Frame extends JFrame {

    private final Connection con;

    public Member3Frame(Connection con) throws Exception {
        super("Housing and Amelioration Program - Applications");
        this.con = con;
        ApplicationDao dao = new ApplicationDao(con);

        ApplicationPanel applications = new ApplicationPanel(dao);
        Report3Panel report = new Report3Panel(dao);

        JTabbedPane tabs = new JTabbedPane();
        tabs.addTab("Applications", applications);
        tabs.addTab("Report 3: Applications by Locality, Stream and State", report);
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
                new Member3Frame(DBConnection.getConnection()).setVisible(true);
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