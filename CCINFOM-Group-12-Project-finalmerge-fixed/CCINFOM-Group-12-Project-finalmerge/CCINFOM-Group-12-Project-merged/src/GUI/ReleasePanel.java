package GUI;

import DataAccessObjects.ReleaseDao;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;

public class ReleasePanel extends JPanel {

    private final ReleaseDao dao;

    private final JTextField relNo = new JTextField(10);
    private final JTextField appNo = new JTextField(10);
    private final JTextField hhNo = new JTextField(8);
    private final JTextField from = new JTextField(9);
    private final JTextField to = new JTextField(9);
    private final JTextField payRef = new JTextField(10);
    private final JTextField itemCode = new JTextField(8);
    private final JComboBox<UiHelper.Choice> purpose, form, mode;

    // columns returned by sp_release_search
    private static final int COL_REL = 0, COL_APP = 1, COL_HH = 2, COL_TYPE = 5;
    private final DefaultTableModel model = UiHelper.tableModel("Release", "Application", "Household",
            "Representative", "Date", "Purpose", "Form", "Amount / method or item / quantity");
    private final JTable table = UiHelper.table(model);
    private final JLabel status = new JLabel(" ");

    public ReleasePanel(ReleaseDao dao) throws Exception {
        super(new BorderLayout(8, 8));
        this.dao = dao;
        setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));
        purpose = UiHelper.combo(dao.purposes(), true);
        mode = UiHelper.combo(dao.payModes(), true);
        java.util.List<String[]> forms = new java.util.ArrayList<>();
        forms.add(new String[]{"Cash", "Cash"});
        forms.add(new String[]{"InKind", "In-kind (goods)"});
        form = UiHelper.combo(forms, true);

        // ---- search bar ----
        JPanel search = new JPanel(new GridLayout(2, 1));
        search.setBorder(BorderFactory.createTitledBorder("Search releases (leave blank for no filter; dates yyyy-MM-dd)"));
        JPanel row1 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        JPanel row2 = new JPanel(new FlowLayout(FlowLayout.LEFT));
        row1.add(new JLabel("Release")); row1.add(relNo);
        row1.add(new JLabel("Application")); row1.add(appNo);
        row1.add(new JLabel("Household")); row1.add(hhNo);
        row1.add(new JLabel("Released from")); row1.add(from);
        row1.add(new JLabel("to")); row1.add(to);
        row2.add(new JLabel("Purpose")); row2.add(purpose);
        row2.add(new JLabel("Form")); row2.add(form);
        row2.add(new JLabel("Payment ref")); row2.add(payRef);
        row2.add(new JLabel("Item")); row2.add(itemCode);
        row2.add(new JLabel("Method")); row2.add(mode);
        JButton find = new JButton("Search");
        JButton clear = new JButton("Clear");
        row2.add(find); row2.add(clear);
        search.add(row1); search.add(row2);
        find.addActionListener(e -> search());
        clear.addActionListener(e -> {
            for (JTextField f : new JTextField[]{relNo, appNo, hhNo, from, to, payRef, itemCode}) f.setText("");
            purpose.setSelectedIndex(0); form.setSelectedIndex(0); mode.setSelectedIndex(0);
            search();
        });
        add(search, BorderLayout.NORTH);

        add(new JScrollPane(table), BorderLayout.CENTER);

        // ---- actions ----
        JButton addBtn = new JButton("Record release...");
        JButton editBtn = new JButton("Open / correct");
        JButton deleteBtn = new JButton("Delete (entered by mistake)");
        addBtn.addActionListener(e -> openDialog(null));
        editBtn.addActionListener(e -> {
            String rel = selectedRelease();
            if (rel != null) openDialog(rel);
        });
        deleteBtn.addActionListener(e -> delete());
        table.addMouseListener(new java.awt.event.MouseAdapter() {     // double-click opens the release
            @Override public void mouseClicked(java.awt.event.MouseEvent e) {
                if (e.getClickCount() == 2 && selectedRelease() != null) openDialog(selectedRelease());
            }
        });

        JPanel bottom = new JPanel(new BorderLayout());
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        buttons.add(addBtn); buttons.add(editBtn); buttons.add(deleteBtn);
        bottom.add(status, BorderLayout.WEST);
        bottom.add(buttons, BorderLayout.EAST);
        add(bottom, BorderLayout.SOUTH);

        search();
    }

    private void search() {
        try {
            UiHelper.fill(model, dao.searchReleases(UiHelper.text(relNo), UiHelper.text(appNo),
                    UiHelper.text(hhNo),
                    UiHelper.date(this, from, "From date", false), UiHelper.date(this, to, "To date", false),
                    UiHelper.code(purpose), UiHelper.code(form), UiHelper.code(mode),
                    UiHelper.text(payRef), UiHelper.text(itemCode)));
            status.setText(model.getRowCount() == 0
                    ? "No releases match the search." : model.getRowCount() + " release(s)");
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private String selectedRelease() {
        Object v = UiHelper.selected(table, COL_REL);
        if (v == null) JOptionPane.showMessageDialog(this, "Select a release in the list first.");
        return v == null ? null : v.toString();
    }

    /** The form of the selected row, so the dialog opens the right detail panel. */
    private String selectedForm() {
        Object v = UiHelper.selected(table, COL_TYPE);
        return v == null ? "Cash" : v.toString();
    }

    private void openDialog(String rel) {
        try {
            ReleaseDialog d = new ReleaseDialog(SwingUtilities.getWindowAncestor(this), dao, rel, selectedForm());
            d.setVisible(true);
            if (d.wasSaved()) search();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    private void delete() {
        String rel = selectedRelease();
        if (rel == null) return;
        if (!UiHelper.confirm(this, "Delete release " + rel + "?\n\n"
                + "Only an entry that did not represent a valid completed distribution can be deleted.\n"
                + "A real cash or item release stays recorded.")) return;
        try {
            dao.deleteErroneousRelease(rel, true);
            UiHelper.info(this, "Release " + rel + " deleted.");
            search();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** Reloads the list (used when returning to this tab). */
    public void refresh() { search(); }
}
