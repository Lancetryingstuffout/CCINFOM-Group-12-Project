package GUI;

import DataAccessObjects.ReleaseDao;
import DataAccessObjects.ReleaseDao.Release;

import javax.swing.*;
import java.awt.*;
import java.math.BigDecimal;
import java.time.LocalDate;

/**
 * Records a new release or corrects a saved one.
 * Only the applicable detail panel is shown: cash fields for a Cash release,
 * item fields for an InKind release, so a goods release never shows a peso amount.
 */
public class ReleaseDialog extends JDialog {

    private final ReleaseDao dao;
    private final Release loaded;          // the release as it was opened (null when adding)
    private boolean saved = false;

    private final JTextField relNo = new JTextField(14);
    private final JComboBox<UiHelper.Choice> application;
    private final JTextField relDate = new JTextField(10);
    private final JComboBox<UiHelper.Choice> purpose;
    private final JTextArea remarks = new JTextArea(2, 26);

    // cash details
    private final JPanel cashPanel;
    private final JTextField amount = new JTextField(10);
    private final JComboBox<UiHelper.Choice> mode;
    private final JTextField payRef = new JTextField(14);

    // in-kind details
    private final JPanel inkindPanel;
    private final JComboBox<UiHelper.Choice> item;
    private final JTextField qty = new JTextField(8);
    private final JLabel measure = new JLabel(" ");

    public ReleaseDialog(Window owner, ReleaseDao dao, String relNoToEdit, String formToUse) throws Exception {
        super(owner, relNoToEdit == null ? "Record release" : "Correct release " + relNoToEdit,
              ModalityType.APPLICATION_MODAL);
        this.dao = dao;

        application = new JComboBox<>();
        fillApplications();
        purpose = UiHelper.combo(dao.purposes(), false);
        mode = UiHelper.combo(dao.payModes(), false);
        item = new JComboBox<>();
        fillItems();

        JPanel content = new JPanel(new BorderLayout(8, 8));
        content.setBorder(BorderFactory.createEmptyBorder(10, 10, 10, 10));

        String type;
        if (relNoToEdit == null) {
            loaded = null;
            relDate.setText(LocalDate.now().toString());
            type = formToUse;
        } else {
            loaded = dao.readRelease(relNoToEdit);
            if (loaded == null) throw new Exception("That release no longer exists.");
            relNo.setText(loaded.relNo);
            relNo.setEditable(false);                             // the release reference never changes
            relDate.setText(loaded.relDate.toString());
            UiHelper.select(purpose, loaded.purpCode);
            remarks.setText(loaded.remarks == null ? "" : loaded.remarks);
            type = loaded.relType;
        }
        final boolean isCash = "Cash".equals(type);

        // ---- the two detail panels: only one is ever visible ----
        cashPanel = UiHelper.form(
                "Amount (pesos)", amount,
                "Payment method", mode,
                "Payment reference", payRef);
        cashPanel.setBorder(BorderFactory.createTitledBorder("Cash details"));
        inkindPanel = new JPanel(new BorderLayout(6, 6));
        inkindPanel.setBorder(BorderFactory.createTitledBorder("In-kind details (one item per release)"));
        item.addActionListener(e -> showMeasure());
        inkindPanel.add(UiHelper.form(
                "Item", item,
                "Quantity", qty), BorderLayout.NORTH);
        inkindPanel.add(measure, BorderLayout.SOUTH);

        JButton switchBtn = null;
        if (loaded == null) {
            // only a new release can choose its form; a saved one can never switch
            switchBtn = new JButton(isCash ? "Form: Cash  (switch to In-kind)" : "Form: In-kind  (switch to Cash)");
            switchBtn.addActionListener(e -> {
                boolean nowCash = cashPanel.isVisible();
                cashPanel.setVisible(!nowCash);
                inkindPanel.setVisible(nowCash);
                ((JButton) e.getSource()).setText(nowCash ? "Form: In-kind  (switch to Cash)" : "Form: Cash  (switch to In-kind)");
                pack();
            });
        }

        // prefill detail values when correcting
        if (loaded != null) {
            if (isCash) {
                amount.setText(loaded.amount.toPlainString());
                UiHelper.select(mode, loaded.modeCode);
                payRef.setText(loaded.payRef);
            } else {
                UiHelper.selectItem(item, loaded.itemCode);
                qty.setText(loaded.qty.toPlainString());
            }
        }

        JPanel fields = new JPanel(new BorderLayout(8, 8));
        fields.add(UiHelper.form(
                "Release reference", relNo,
                "Approved application", application,
                "Release date (yyyy-MM-dd)", relDate,
                "Purpose", purpose), BorderLayout.NORTH);
        JPanel detailsWrap = new JPanel(new BorderLayout());
        detailsWrap.add(new JLabel("Remarks (optional)"), BorderLayout.NORTH);
        remarks.setLineWrap(true);
        detailsWrap.add(new JScrollPane(remarks), BorderLayout.CENTER);
        detailsWrap.setPreferredSize(new Dimension(360, 70));
        fields.add(detailsWrap, BorderLayout.CENTER);

        JPanel center = new JPanel(new GridLayout(1, 2, 8, 8));
        center.add(fields);
        JPanel detailSide = new JPanel(new BorderLayout());
        detailSide.add(cashPanel, BorderLayout.NORTH);
        detailSide.add(inkindPanel, BorderLayout.NORTH);
        center.add(detailSide);
        cashPanel.setVisible(isCash);
        inkindPanel.setVisible(!isCash);
        content.add(center, BorderLayout.CENTER);

        if (switchBtn != null) {
            JPanel north = new JPanel(new FlowLayout(FlowLayout.LEFT));
            north.add(switchBtn);
            content.add(north, BorderLayout.NORTH);
        }

        JButton save = new JButton(loaded == null ? "Record release" : "Save corrections");
        JButton cancel = new JButton("Cancel");
        save.addActionListener(e -> save());
        cancel.addActionListener(e -> dispose());
        JPanel buttons = new JPanel(new FlowLayout(FlowLayout.RIGHT));
        buttons.add(cancel);
        buttons.add(save);
        content.add(buttons, BorderLayout.SOUTH);

        setContentPane(content);
        getRootPane().setDefaultButton(save);
        pack();
        setLocationRelativeTo(owner);
    }

        // the current form, read from which detail panel is visible
        // (no method needed; save() checks visibility directly)

    private void fillApplications() throws Exception {
        application.addItem(new UiHelper.Choice(null, "(choose an approved application)"));
        for (Object[] r : dao.eligibleApplications(null)) {
            // app_no, hh_no, representative, aidtype, decdate, state
            application.addItem(new UiHelper.Choice(String.valueOf(r[0]),
                    r[0] + "  -  " + r[2] + "  (" + r[3] + ")"));
        }
    }

    private void fillItems() throws Exception {
        item.addItem(new UiHelper.Choice(null, "(choose an item)"));
        for (Object[] r : dao.items(null)) {
            // itemcode, itemname, measure
            item.addItem(new UiHelper.Choice(String.valueOf(r[0]), r[1] + "  (" + r[2] + ")"));
        }
    }

    private void showMeasure() {
        // the dropdown text already shows "itemname (measure)"; echo it below the form
        UiHelper.Choice c = (UiHelper.Choice) item.getSelectedItem();
        measure.setText(c == null || c.code == null ? " " : "Selected: " + c.name);
    }

    private void save() {
        try {
            Release r = new Release();
            r.relNo = UiHelper.text(relNo);
            if (r.relNo == null) throw new UiHelper.InputException("Release reference is required.");
            UiHelper.Choice app = (UiHelper.Choice) application.getSelectedItem();
            if (app == null || app.code == null)
                throw new UiHelper.InputException("Choose an approved application.");
            r.appNo = app.code;
            r.relDate = UiHelper.date(this, relDate, "Release date", true);
            UiHelper.Choice purp = (UiHelper.Choice) purpose.getSelectedItem();
            if (purp == null || purp.code == null) throw new UiHelper.InputException("Choose a purpose.");
            r.purpCode = purp.code;
            String rem = remarks.getText().trim();
            r.remarks = rem.isEmpty() ? null : rem;

            boolean cash = loaded != null ? "Cash".equals(loaded.relType) : cashPanel.isVisible();
            if (cash) {
                try {
                    r.amount = new BigDecimal(amount.getText().trim());
                } catch (NumberFormatException ex) {
                    throw new UiHelper.InputException("Amount must be a number, e.g. 15000.00.");
                }
                UiHelper.Choice m = (UiHelper.Choice) mode.getSelectedItem();
                if (m == null || m.code == null) throw new UiHelper.InputException("Choose a payment method.");
                r.modeCode = m.code;
                r.payRef = UiHelper.text(payRef);
                if (r.payRef == null) throw new UiHelper.InputException("Payment reference is required.");
            } else {
                UiHelper.Choice i = (UiHelper.Choice) item.getSelectedItem();
                if (i == null || i.code == null) throw new UiHelper.InputException("Choose an item.");
                r.itemCode = i.code;
                try {
                    r.qty = new BigDecimal(qty.getText().trim());
                } catch (NumberFormatException ex) {
                    throw new UiHelper.InputException("Quantity must be a number.");
                }
            }

            if (loaded == null) {
                if (cash) dao.createCashRelease(r); else dao.createInkindRelease(r);
                UiHelper.info(this, "Release " + r.relNo + " recorded.");
            } else {
                dao.correctRelease(loaded, r);   // refused if someone else saved since it was opened
                UiHelper.info(this, "Release " + r.relNo + " corrected.");
            }
            saved = true;
            dispose();
        } catch (Exception ex) {
            UiHelper.error(this, ex);
        }
    }

    /** True if the release was recorded or corrected. */
    public boolean wasSaved() { return saved; }
}
