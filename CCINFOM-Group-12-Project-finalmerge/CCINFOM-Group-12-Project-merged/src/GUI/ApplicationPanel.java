package GUI;

import DataAccessObjects.ApplicationDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;
import java.time.LocalDate;
import java.util.ArrayList;
import java.util.List;

/** Member 3: search, add, edit and delete applications. */
public class ApplicationPanel extends JPanel {

    private final ApplicationDao dao;

    private final JTextField appNo = new JTextField(12);
    private final JTextField hhNo = new JTextField(10);
    private final JTextField repName = new JTextField(12);
    private final JTextField from = new JTextField(9);
    private final JTextField to = new JTextField(9);
    private final JComboBox<UiHelper.Choice> dateBasis, stream, barangay, state;

    private final DefaultTableModel model = UiHelper.tableModel("Application", "Household",
            "Representative", "Applied", "Stream", "Size", "Brgy code", "Barangay", "State", "Decided");
    private final JTable table = UiHelper.table(model);
    private final JLabel status = new JLabel(" ");

    public ApplicationPanel(ApplicationDao dao) throws Exception {
        this.dao = dao;

        List<String[]> bases = new ArrayList<>();
        bases.add(new String[] {"APP", "Application date"});
        bases.add(new String[] {"DEC", "Decision date"});
        dateBasis = UiHelper.combo(bases, false);
        stream    = UiHelper.combo(dao.streams(), true);
        barangay  = UiHelper.combo(dao.barangays(), true);
        state     = UiHelper.combo(dao.applicationStates(), true);

        setLayout(new BorderLayout(8, 8));
        setBorder(BorderFactory.createEmptyBorder(8, 8, 8, 8));

        // ---- search filters ----
        JPanel row1 = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 2));
        row1.add(new JLabel("Application ref"));
        row1.add(appNo);
        row1.add(new JLabel("Household"));
        row1.add(hhNo);
        row1.add(new JLabel("Representative name"));
        row1.add(repName);
        row1.add(new JLabel("Stream"));
        row1.add(stream);
        row1.add(new JLabel("State"));
        row1.add(state);

        JButton search = new JButton("Search");
        JButton clear = new JButton("Clear");
        JPanel row2 = new JPanel(new FlowLayout(FlowLayout.LEFT, 6, 2));
        row2.add(new JLabel("Barangay"));
        row2.add(barangay);
        row2.add(new JLabel("Date basis"));
        row2.add(dateBasis);
        row2.add(new JLabel("From (yyyy-MM-dd)"));
        row2.add(from);
        row2.add(new JLabel("To"));
        row2.add(to);
        row2.add(search);
        row2.add(clear);

        JPanel filters = new JPanel(new GridLayout(2, 1));
        filters.setBorder(BorderFactory.createTitledBorder("Search applications (blank = no restriction)"));
        filters.add(row1);
        filters.add(row2);
        add(filters, BorderLayout.NORTH);

        // ---- results ----
        add(new JScrollPane(table), BorderLayout.CENTER);

        // ---- buttons ----
        JButton add = new JButton("Add application...");
        JButton edit = new JButton("Open / edit selected...");
        JButton delete = new JButton("Delete selected (entered in error)");
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.LEFT));
        buttons.add(add);
        buttons.add(edit);
        buttons.add(delete);
        JPanel south = new JPanel(new BorderLayout());
        south.add(buttons, BorderLayout.NORTH);
        south.add(status, BorderLayout.SOUTH);
        add(south, BorderLayout.SOUTH);

        search.addActionListener(e -> search());
        clear.addActionListener(e -> clear());
        add.addActionListener(e -> openDialog(null));
        edit.addActionListener(e -> editSelected());
        delete.addActionListener(e -> deleteSelected());
        table.addMouseListener(new MouseAdapter() {
            @Override public void mouseClicked(MouseEvent e) {
                if (e.getClickCount() == 2) editSelected();
            }
        });
        for (JTextField f : new JTextField[] {appNo, hhNo, repName, from, to}) {
            f.addActionListener(e -> search());
        }

        search();          // list everything at first
    }

    // ---- actions ----

    private void search() {
        try {
            LocalDate d1 = UiHelper.date(this, from, "From date", false);
            LocalDate d2 = UiHelper.date(this, to, "To date", false);
            List<Object[]> rows = dao.searchApplications(
                    UiHelper.text(appNo), UiHelper.text(hhNo), UiHelper.text(repName),
                    UiHelper.code(dateBasis), d1, d2,
                    UiHelper.code(stream), UiHelper.code(barangay), UiHelper.code(state));
            UiHelper.fill(model, rows);
            if (rows.isEmpty()) {
                status.setText("No applications match this search. Loosen a filter or press Clear. "
                        + "(An empty result does not mean a household is ineligible.)");
            } else {
                status.setText(rows.size() + " application(s) found. Newest first.");
            }
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private void clear() {
        appNo.setText("");
        hhNo.setText("");
        repName.setText("");
        from.setText("");
        to.setText("");
        stream.setSelectedIndex(0);
        barangay.setSelectedIndex(0);
        state.setSelectedIndex(0);
        dateBasis.setSelectedIndex(0);
        search();
    }

    private String selectedAppNo() {
        Object v = UiHelper.selected(table, 0);
        if (v == null) {
            JOptionPane.showMessageDialog(this, "Click an application in the list first.");
            return null;
        }
        return v.toString();
    }

    private void editSelected() {
        String no = selectedAppNo();
        if (no != null) openDialog(no);
    }

    /** appNo null = add a new application. */
    private void openDialog(String appNoToEdit) {
        try {
            ApplicationFormDialog dlg = new ApplicationFormDialog(
                    SwingUtilities.getWindowAncestor(this), dao, appNoToEdit);
            dlg.setVisible(true);
            if (dlg.wasSaved()) search();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private void deleteSelected() {
        String no = selectedAppNo();
        if (no == null) return;
        if (!UiHelper.confirm(this, "Delete application " + no + "?\n\n"
                + "Only use this for an application entered in error. "
                + "It cannot be undone, and it is refused if allocations or releases depend on it.")) {
            return;
        }
        try {
            dao.deleteApplication(no, true);
            UiHelper.info(this, "Application " + no + " deleted.");
            search();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }
}