package GUI;

import DataAccessObjects.DBConnection;
import DataAccessObjects.ReleaseDao;

import javax.swing.*;
import java.awt.*;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.sql.Connection;


public class Member4Frame extends JFrame {

    private final Connection con;

    public Member4Frame(Connection con) throws Exception {
        super("Housing and Amelioration Program - Assistance Releases and Cash Distribution");
        this.con = con;
        ReleaseDao dao = new ReleaseDao(con);

        ReleasePanel releases = new ReleasePanel(dao);
        Report4Panel report = new Report4Panel(dao);

        JTabbedPane tabs = new JTabbedPane();
        tabs.addTab("Releases", releases);
        tabs.addTab("Report 4: Cash Releases by Stream, Purpose, and Method", report);
        tabs.addChangeListener(e -> {                 // always show fresh data when switching tabs
            if (tabs.getSelectedComponent() == releases) releases.refresh();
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
                new Member4Frame(DBConnection.getConnection()).setVisible(true);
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
