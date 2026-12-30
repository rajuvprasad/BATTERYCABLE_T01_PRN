using System;
using System.Configuration;
using System.Text;
using System.Windows.Forms;

namespace Cable_Line_Test
{
    // HELP > Label Print Info: the label printer and the placeholders a PRN label file can use
    public partial class LabelPrintInfo : Form
    {
        public LabelPrintInfo()
        {
            InitializeComponent();
            txt_Info.Text = buildInfoText();
            txt_Info.Select(0, 0);
        }

        private string buildInfoText()
        {
            var settings = ConfigurationManager.OpenExeConfiguration(ConfigurationUserLevel.None).AppSettings.Settings;
            string machineID = settings["MACHINE_ID"]?.Value ?? string.Empty;
            bool machineIDUsable = machineID.Length >= 2;

            // Example values use today's date, this PC's machine ID and lot number 12
            var sample = new Common.LabelData
            {
                AlcCode = "<scanned ALC>",
                PartNumber = "<from part settings>",
                PartName = "<from part settings>",
                CarMaker = "<from part settings>",
                CarModel = "<from part settings>",
                Transmission = "<from part settings>",
                Engine = "<from part settings>",
                Variant = "<from part settings>",
                LotNo = 12.ToString("D7"),
                MachineID = machineIDUsable ? machineID : "MC01",
                TestDateTime = DateTime.Now
            };
            sample.TraceabilityCode = Common.LabelPlaceholders.TraceabilityCode(sample.TestDateTime, sample.MachineID, sample.LotNo);

            var sb = new StringBuilder();
            sb.AppendLine("LABEL PRINTER");
            sb.AppendLine("  Printer name     : " + Common.Constants.printerName);
            sb.AppendLine("  Label file folder: " + AppDomain.CurrentDomain.BaseDirectory);
            sb.AppendLine("  Machine ID       : " + (machineID.Length > 0 ? machineID : "(not set)"));
            sb.AppendLine();
            sb.AppendLine("PLACEHOLDERS IN THE PRN LABEL FILE");
            if (!machineIDUsable)
                sb.AppendLine("  (examples use machine ID MC01 - set this PC's machine ID on the Admin page)");
            sb.AppendLine();
            sb.AppendLine(string.Format("  {0,-24}{1,-58}{2}", "Placeholder", "Replaced with", "Example"));
            sb.AppendLine("  " + new string('-', 106));
            foreach (var p in Common.LabelPlaceholders.All)
                sb.AppendLine(string.Format("  {0,-24}{1,-58}{2}", p.Token, p.Description, p.Value(sample)));
            sb.AppendLine();
            sb.AppendLine("RULES");
            sb.AppendLine("  - Placeholders are case-sensitive; a misspelt placeholder is printed as it is.");
            sb.AppendLine("  - Date and time are the test time, the same as saved in the test data.");
            sb.AppendLine("  - The label file name must match the name selected for the part exactly");
            sb.AppendLine("    (no \".prn\" is added). Keep label files in the label file folder above.");
            sb.AppendLine("  - BarcodePrintFileNames.txt: file names separated by commas, no spaces or line breaks.");
            sb.AppendLine("  - The label is printed only after the test data is saved.");
            return sb.ToString();
        }

        private void LabelPrintInfo_KeyDown(object sender, KeyEventArgs e)
        {
            if (e.KeyCode == Keys.Escape)
            {
                this.Close();
            }
        }

        private void LabelPrintInfo_Deactivate(object sender, EventArgs e)
        {
            this.Close();
        }
    }
}
