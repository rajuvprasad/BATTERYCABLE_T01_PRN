using System.Configuration;
using System.Windows.Forms;

namespace Cable_Line_Test.Common
{
    // The machine ID (3 characters, e.g. T01) is set on the Admin page and kept in this PC's exe.config.
    // install.sh replaces that file, so it has to be set again after every install.
    static class MachineIDSetting
    {
        public static string Read()
        {
            var settings = ConfigurationManager.OpenExeConfiguration(ConfigurationUserLevel.None).AppSettings.Settings;
            return (settings["MACHINE_ID"]?.Value ?? string.Empty).Trim();
        }

        // Tells the user what to do and returns false if the machine ID is missing
        public static bool CheckIsSet()
        {
            if (Read().Length == 3)
                return true;

            MessageBox.Show("Machine ID is not set. Go to the Admin page and SET the Machine ID first.", "Configuration Pending", MessageBoxButtons.OK, MessageBoxIcon.Stop);
            return false;
        }
    }
}