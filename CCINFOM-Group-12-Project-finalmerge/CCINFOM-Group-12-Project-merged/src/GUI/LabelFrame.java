package GUI;

import DataAccessObjects.DBConnection;
import DataAccessObjects.LabelDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.awt.event.WindowAdapter;
import java.awt.event.WindowEvent;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.List;

/**
 * Shared labels: correct a barangay, project or item name in one place.
 * Every household, application, unit and release that uses the code shows the corrected name.
 * Codes are never changed here, and a project's barangay or an item's measure is not edited,
 * because that would change the meaning of records already saved.
 */
public class LabelFrame extends JFrame {

    /** Loads the rows for one tab. */
    private interface Loader { List<Object[]> load() throws SQLException; }

    /** Saves a corrected name. */
    private interface Renamer { void rename(String code, String oldName, String newName) throws SQLException; }

    public LabelFrame(Connection con) {
        super("Housing and Amelioration Program - Shared Labels");
        LabelDao dao = new LabelDao(con);

        JTabbedPane tabs = new JTabbedPane();
        tabs.addTab("Barangays", new LabelPanel("barangay", dao::barangays, dao::renameBarangay,
                "Code", "Barangay name", "Households", "Applications", "Projects"));
        tabs.addTab("Projects", new LabelPanel("project", dao::projects, dao::renameProject,
                "Code", "Project name", "Barangay", "Housing units"));
        tabs.addTab("Items", new LabelPanel("item", dao::items, dao::renameItem,
                "Code", "Item name", "Measure", "In-kind releases"));
        setContentPane(tabs);

        setDefaultCloseOperation(DISPOSE_ON_CLOSE);
        addWindowListener(new WindowAdapter() {
            @Override public void windowClosed(WindowEvent e) {
                try { con.close(); } catch (Exception ignored) { }
            }
        });
        setSize(new Dimension(800, 480));
        setLocationRelativeTo(null);
    }

    /** One tab: the list of codes and names, with a button to correct the selected name. */
    private static class LabelPanel extends JPanel {
        private final String label;
        private final Loader loader;
        private final Renamer renamer;
        private final DefaultTableModel model;
        private final JTable table;

        LabelPanel(String label, Loader loader, Renamer renamer, String... columns) {
            super(new BorderLayout(6, 6));
            this.label = label;
            this.loader = loader;
            this.renamer = renamer;
            setBorder(BorderFactory.createEmptyBorder(8, 8, 8, 8));

            model = UiHelper.tableModel(columns);
            table = UiHelper.table(model);

            JButton correct = new JButton("Correct selected name...");
            JButton refresh = new JButton("Refresh");
            correct.addActionListener(e -> correctSelected());
            refresh.addActionListener(e -> refresh());

            JLabel note = new JLabel("Correcting a name updates it everywhere the code is used. "
                    + "The code itself does not change.");
            JPanel buttons = new JPanel(new FlowLayout(FlowLayout.LEFT));
            buttons.add(correct);
            buttons.add(refresh);

            add(note, BorderLayout.NORTH);
            add(new JScrollPane(table), BorderLayout.CENTER);
            add(buttons, BorderLayout.SOUTH);
            refresh();
        }

        void refresh() {
            try {
                UiHelper.fill(model, loader.load());
            } catch (SQLException ex) {
                UiHelper.error(this, ex);
            }
        }

        private void correctSelected() {
            String code = (String) UiHelper.selected(table, 0);
            String oldName = (String) UiHelper.selected(table, 1);
            if (code == null) {
                UiHelper.info(this, "Select a " + label + " in the list first.");
                return;
            }
            Object answer = JOptionPane.showInputDialog(this,
                    "Code: " + code + "\nCurrent name: " + oldName + "\n\nCorrected name:",
                    "Correct " + label + " name", JOptionPane.PLAIN_MESSAGE, null, null, oldName);
            if (answer == null) return;                       // cancelled
            String newName = answer.toString().trim();
            if (newName.isEmpty()) {
                UiHelper.info(this, "The name cannot be blank.");
                return;
            }
            if (newName.equals(oldName)) return;              // nothing changed

            if (!UiHelper.confirm(this, "Change \"" + oldName + "\" to \"" + newName + "\"?\n"
                    + "Every record using " + code + " will show the new name.")) return;
            try {
                // oldName is the name staff saw; the procedure refuses the save if it changed since
                renamer.rename(code, oldName, newName);
                UiHelper.info(this, "The " + label + " name was corrected.");
            } catch (SQLException ex) {
                UiHelper.error(this, ex);
            }
            refresh();
        }
    }

    /** Connects and shows the window; shows a message if the database can't be reached. */
    public static void open() {
        SwingUtilities.invokeLater(() -> {
            try {
                new LabelFrame(DBConnection.getConnection()).setVisible(true);
            } catch (Exception ex) {
                JOptionPane.showMessageDialog(null,
                        "Could not open the database:\n" + ex.getMessage(),
                        "Connection problem", JOptionPane.ERROR_MESSAGE);
            }
        });
    }
}
