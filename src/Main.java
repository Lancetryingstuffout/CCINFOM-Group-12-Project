import GUI.Member1Frame;
import GUI.Member2Frame;
// import Views.Member3Frame;
// import Views.Member4Frame;

import javax.swing.*;
import java.awt.*;

public class Main {
    public static void main(String[] args) {
        SwingUtilities.invokeLater(() -> {
            JFrame menu = new JFrame("Housing and Amelioration Program Management");
            JPanel p = new JPanel(new GridLayout(5, 1, 10, 10));
            p.setBorder(BorderFactory.createEmptyBorder(20, 20, 20, 20));

            JButton households   = new JButton("Households (Member 1)");
            JButton units        = new JButton("Housing Units and Allocations (Member 2)");
            JButton applications = new JButton("Applications (Member 3)");
            JButton releases     = new JButton("Assistance Releases (Member 4)");
            JButton exit         = new JButton("Exit");

            households.addActionListener(e -> Member1Frame.open());         // Member 1
            units.addActionListener(e -> Member2Frame.open());
            // applications.addActionListener(e -> Member3Frame.open());    // Member 3
            // releases.addActionListener(e -> Member4Frame.open());        // Member 4
            exit.addActionListener(e -> System.exit(0));

            for (JButton b : new JButton[]{households, units, applications, releases, exit}) p.add(b);
            menu.setContentPane(p);
            menu.setDefaultCloseOperation(JFrame.EXIT_ON_CLOSE);   // only the menu exits the app
            menu.setSize(420, 320);
            menu.setLocationRelativeTo(null);
            menu.setVisible(true);
        });
    }
}
