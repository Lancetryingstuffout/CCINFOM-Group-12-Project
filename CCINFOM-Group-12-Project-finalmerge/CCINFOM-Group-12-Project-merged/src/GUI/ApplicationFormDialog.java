package GUI;

import DataAccessObjects.ApplicationDao;
import DataAccessObjects.ApplicationDao.Application;
import DataAccessObjects.ApplicationDao.Household;

import javax.swing.*;
import javax.swing.table.DefaultTableModel;
import java.awt.*;
import java.awt.event.MouseAdapter;
import java.awt.event.MouseEvent;
import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Member 3: add or edit one application.
 * Adding: choose a household, its current details are copied into the application as a snapshot.
 * Editing: corrects the snapshot and the stream details; the state is changed with "Record decision".
 */
public class ApplicationFormDialog extends JDialog {

    private final ApplicationDao dao;
    private final Application loaded;     // the application as it was opened (null when adding)
    private boolean saved = false;

    private final JTextField appNo = new JTextField(14);
    private final JTextField hhNo = new JTextField(14);
    private final JLabel representative = new JLabel("(no household chosen yet)");
    private final JLabel stateLabel = new JLabel("Submitted");
    private final JTextField appDate = new JTextField(10);
    private final JTextField hhSize = new JTextField(5);
    private final JTextField income = new JTextField(12);
    private final JTextField incDate = new JTextField(10);
    private final JTextField fromAddr = new JTextField(28);
    private final JTextField needBy = new JTextField(10);
    private final JTextField propRef = new JTextField(20);
    private final JTextField workDesc = new JTextField(28);
    private final JComboBox<UiHelper.Choice> stream, barangay;
    private final JButton findHousehold = new JButton("Find household...");

    public ApplicationFormDialog(Window owner, ApplicationDao dao, String appNoToEdit) throws Exception {
        super(owner, appNoToEdit == null ? "Add application" : "Edit application " + appNoToEdit,
              ModalityType.APPLICATION_MODAL);
        this.dao = dao;

        stream   = UiHelper.combo(dao.streams(), false);
        barangay = UiHelper.combo(dao.barangays(), false);
        hhNo.setEditable(false);          // chosen with "Find household", never typed

        JPanel content = new JPanel(new BorderLayout(8, 8));
        content.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        boolean locked = false;           // true when allocations or releases depend on the application
        List2 allocations = null, releases = null;

        if (appNoToEdit == null) {
            loaded = null;
            appDate.setText(LocalDate.now().toString());
            UiHelper.select(stream, ApplicationDao.PLACEMENT);
            stateLabel.setText("Submitted (new requests always start here)");
        } else {
            loaded = dao.readApplication(appNoToEdit);
            if (loaded == null) throw new Exception("That application no longer exists.");
            appNo.setText(loaded.appNo);
            appNo.setEditable(false);                       // the reference never changes
            hhNo.setText(loaded.hhNo);
            findHousehold.setEnabled(false);                // the household never changes
            representative.setText(loaded.repLast + ", " + loaded.repFrst);
            appDate.setText(String.valueOf(loaded.appDate));
            UiHelper.select(stream, loaded.aidType);
            stream.setEnabled(false);                       // the stream never changes
            stateLabel.setText(loaded.statName
                    + (loaded.decDate == null ? "" : "  (decided " + loaded.decDate + ")"));
            hhSize.setText(String.valueOf(loaded.hhSize));
            income.setText(loaded.income == null ? "" : loaded.income.toPlainString());
            incDate.setText(loaded.incDate == null ? "" : loaded.incDate.toString());
            UiHelper.select(barangay, loaded.brgyCode);
            fromAddr.setText(loaded.fromAddr == null ? "" : loaded.fromAddr);
            needBy.setText(loaded.needBy == null ? "" : loaded.needBy.toString());
            propRef.setText(loaded.propRef == null ? "" : loaded.propRef);
            workDesc.setText(loaded.workDesc == null ? "" : loaded.workDesc);

            allocations = new List2(dao.readAllocations(loaded.appNo));
            releases = new List2(dao.readReleases(loaded.appNo));
            locked = !allocations.rows.isEmpty() || !releases.rows.isEmpty();
            if (locked) {
                // saved facts that an allocation or release depends on stay as they are
                appDate.setEditable(false);
                hhSize.setEditable(false);
                income.setEditable(false);
                incDate.setEditable(false);
                barangay.setEnabled(false);
            }
        }

        stream.addActionListener(e -> updateStreamFields());
        updateStreamFields();

        JPanel hhRow = new JPanel(new FlowLayout(FlowLayout.LEFT, 0, 0));
        hhRow.add(hhNo);
        hhRow.add(Box.createHorizontalStrut(6));
        hhRow.add(findHousehold);
        findHousehold.addActionListener(e -> chooseHousehold());

        JPanel north = new JPanel(new BorderLayout());
        north.add(UiHelper.form(
                "Household", hhRow,
                "Representative", representative,
                "Application reference (blank = issue next)", appNo,
                "Application date (yyyy-MM-dd)", appDate,
                "Assistance stream", stream,
                "Current state", stateLabel,
                "Household size at application", hhSize,
                "Income in pesos (blank = unknown)", income,
                "Income date (yyyy-MM-dd)", incDate,
                "Barangay at application", barangay,
                "Originating address (placement only)", fromAddr,
                "Requested placement date (placement only)", needBy,
                "Property reference (repair only)", propRef,
                "Work description (repair only)", workDesc), BorderLayout.CENTER);
        if (locked) {
            JLabel note = new JLabel("<html><i>Allocations or releases depend on this application, so its date and "
                    + "household facts are locked. Only the request details can be corrected.</i></html>");
            note.setBorder(BorderFactory.createEmptyBorder(4, 6, 4, 6));
            north.add(note, BorderLayout.SOUTH);
        }
        content.add(north, BorderLayout.NORTH);

        if (loaded != null) {
            DefaultTableModel allocModel = UiHelper.tableModel("Allocation", "Unit", "Allocated",
                    "State", "Moved in", "Ended");
            UiHelper.fill(allocModel, allocations.rows);
            DefaultTableModel relModel = UiHelper.tableModel("Release", "Date", "Purpose", "Form",
                    "Amount", "Method", "Payment ref", "Item", "Quantity", "Measure");
            UiHelper.fill(relModel, releases.rows);

            JScrollPane s1 = new JScrollPane(UiHelper.table(allocModel));
            s1.setPreferredSize(new Dimension(900, 100));
            s1.setBorder(BorderFactory.createTitledBorder("Linked allocations (read only)"));
            JScrollPane s2 = new JScrollPane(UiHelper.table(relModel));
            s2.setPreferredSize(new Dimension(900, 100));
            s2.setBorder(BorderFactory.createTitledBorder("Linked releases (read only)"));
            JPanel tables = new JPanel(new GridLayout(2, 1, 0, 6));
            tables.add(s1);
            tables.add(s2);
            content.add(tables, BorderLayout.CENTER);
        }

        JButton save = new JButton(loaded == null ? "Add application" : "Save changes");
        JButton cancel = new JButton("Cancel");
        save.addActionListener(e -> save());
        cancel.addActionListener(e -> dispose());
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        if (loaded != null) {
            JButton decide = new JButton("Record decision...");
            decide.addActionListener(e -> recordDecision());
            buttons.add(decide);
        }
        buttons.add(cancel);
        buttons.add(save);
        content.add(buttons, BorderLayout.SOUTH);

        setContentPane(content);
        getRootPane().setDefaultButton(save);
        pack();
        setLocationRelativeTo(owner);
    }

    /** Tiny holder so the constructor can keep the two lists together. */
    private static class List2 {
        final java.util.List<Object[]> rows;
        List2(java.util.List<Object[]> rows) { this.rows = rows; }
    }

    /** Placement fields only for placement requests, repair fields only for repair requests. */
    private void updateStreamFields() {
        boolean placement = ApplicationDao.PLACEMENT.equals(UiHelper.code(stream));
        fromAddr.setEnabled(placement);
        needBy.setEnabled(placement);
        propRef.setEnabled(!placement);
        workDesc.setEnabled(!placement);
        if (placement) {
            propRef.setText("");
            workDesc.setText("");
        } else {
            fromAddr.setText("");
            needBy.setText("");
        }
    }

    // ---- choosing a household (adding only) ----

    private void chooseHousehold() {
        String chosen = pickHousehold();
        if (chosen == null) return;
        try {
            Household h = dao.readHousehold(chosen);
            if (h == null) throw new Exception("That household no longer exists.");
            hhNo.setText(h.hhNo);
            representative.setText(h.repLast + ", " + h.repFrst);
            // copy the household's current details into the application snapshot
            hhSize.setText(String.valueOf(h.hhSize));
            income.setText(h.income == null ? "" : h.income.toPlainString());
            incDate.setText(h.incDate == null ? "" : h.incDate.toString());
            UiHelper.select(barangay, h.brgyCode);
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** Small search window. Returns the chosen household reference, or null. */
    private String pickHousehold() {
        JDialog d = new JDialog(this, "Find household", Dialog.ModalityType.APPLICATION_MODAL);
        JTextField keyword = new JTextField(22);
        DefaultTableModel model = UiHelper.tableModel("Household", "Last name", "First name", "Address",
                "Brgy code", "Barangay", "Size", "Income", "Income date", "Phone", "Registered");
        JTable table = UiHelper.table(model);
        String[] chosen = new String[1];

        Runnable search = () -> {
            try {
                UiHelper.fill(model, dao.searchHouseholds(keyword.getText()));
                if (model.getRowCount() == 0) {
                    JOptionPane.showMessageDialog(d, "No household matches that search. "
                            + "Try a shorter name or leave the box blank to list everyone.");
                }
            } catch (Exception ex) {
                UiHelper.error(d, ex);
            }
        };
        Runnable choose = () -> {
            Object v = UiHelper.selected(table, 0);
            if (v == null) {
                JOptionPane.showMessageDialog(d, "Click a household in the list first.");
                return;
            }
            chosen[0] = v.toString();
            d.dispose();
        };

        JButton go = new JButton("Search");
        JButton select = new JButton("Select");
        go.addActionListener(e -> search.run());
        keyword.addActionListener(e -> search.run());
        select.addActionListener(e -> choose.run());
        table.addMouseListener(new MouseAdapter() {
            @Override public void mouseClicked(MouseEvent e) {
                if (e.getClickCount() == 2) choose.run();
            }
        });

        JPanel top = new JPanel(new FlowLayout(FlowLayout.LEFT));
        top.add(new JLabel("Reference, name, address, barangay or phone:"));
        top.add(keyword);
        top.add(go);
        JPanel bottom = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        bottom.add(select);
        JScrollPane scroll = new JScrollPane(table);
        scroll.setPreferredSize(new Dimension(900, 260));

        JPanel p = new JPanel(new BorderLayout(6, 6));
        p.setBorder(BorderFactory.createEmptyBorder(8, 8, 8, 8));
        p.add(top, BorderLayout.NORTH);
        p.add(scroll, BorderLayout.CENTER);
        p.add(bottom, BorderLayout.SOUTH);
        d.setContentPane(p);
        search.run();                      // blank keyword lists every household
        d.pack();
        d.setLocationRelativeTo(this);
        d.setVisible(true);
        return chosen[0];
    }

    // ---- saving ----

    private void save() {
        try {
            Application a = new Application();
            a.appNo = UiHelper.text(appNo);
            a.hhNo = UiHelper.text(hhNo);
            if (a.hhNo == null) throw new UiHelper.InputException("Choose a household first (Find household...).");
            a.appDate = UiHelper.date(this, appDate, "Application date", true);
            a.aidType = UiHelper.code(stream);
            a.hhSize = UiHelper.whole(hhSize, "Household size", true);

            String inc = UiHelper.text(income);
            if (inc == null) {
                a.income = null;                       // unknown income
            } else {
                try {
                    a.income = new BigDecimal(inc);    // 0 is a known "no income"
                } catch (NumberFormatException ex) {
                    throw new UiHelper.InputException("Income must be a number, e.g. 12000.50, or blank if unknown.");
                }
            }
            a.incDate = UiHelper.date(this, incDate, "Income date", false);
            a.brgyCode = UiHelper.code(barangay);

            if (ApplicationDao.PLACEMENT.equals(a.aidType)) {
                a.fromAddr = UiHelper.text(fromAddr);
                a.needBy = UiHelper.date(this, needBy, "Requested placement date", false);
            } else {
                a.propRef = UiHelper.text(propRef);
                a.workDesc = UiHelper.text(workDesc);
            }

            if (loaded == null) {
                String issued = dao.createApplication(a);
                UiHelper.info(this, "Application " + issued + " added.");
            } else {
                a.appNo = loaded.appNo;
                dao.updateApplication(loaded, a);      // refused if someone else saved since it was opened
                UiHelper.info(this, "Application " + loaded.appNo + " saved.");
            }
            saved = true;
            dispose();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    // ---- decision (editing only) ----

    private void recordDecision() {
        try {
            JComboBox<UiHelper.Choice> newState = UiHelper.combo(dao.applicationStates(), false);
            UiHelper.select(newState, loaded.statCode);
            JTextField decDate = new JTextField(10);
            decDate.setText(LocalDate.now().toString());
            JPanel p = UiHelper.form(
                    "New state", newState,
                    "Decision date (yyyy-MM-dd)", decDate);
            JLabel hint = new JLabel("<html>Approved and Rejected need a decision date. "
                    + "Other states clear it.</html>");
            JPanel wrap = new JPanel(new BorderLayout(0, 6));
            wrap.add(p, BorderLayout.CENTER);
            wrap.add(hint, BorderLayout.SOUTH);

            int answer = JOptionPane.showConfirmDialog(this, wrap,
                    "Record decision for " + loaded.appNo,
                    JOptionPane.OK_CANCEL_OPTION, JOptionPane.PLAIN_MESSAGE);
            if (answer != JOptionPane.OK_OPTION) return;

            String code = UiHelper.code(newState);
            LocalDate when = UiHelper.date(this, decDate, "Decision date", false);
            dao.decide(loaded.appNo, code, when, loaded.statCode, loaded.decDate);
            UiHelper.info(this, "State of " + loaded.appNo + " updated.");
            saved = true;
            dispose();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** True if the application was added, saved or decided. */
    public boolean wasSaved() { return saved; }
}