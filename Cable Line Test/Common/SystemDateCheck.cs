using System;
using System.Data.OleDb;
using System.Windows.Forms;

namespace Cable_Line_Test.Common
{
    // The line PC is offline, so its clock cannot be synced. If the system date is earlier than the latest test
    // recorded in TESTING_DATA, someone has set the clock back: warn the operator and refuse to start.
    class SystemDateCheck
    {
        private const string dateFormat = "dd-MM-yyyy";

        private const string title = "SYSTEM DATE ERROR / கணினி தேதி பிழை / सिस्टम तारीख त्रुटि";

        // {0} = current system date, {1} = last recorded test date
        private const string message =
            "கணினித் தேதியில் மாற்றம் செய்யப்பட்டுள்ளது!\n" +
            "தற்போதைய கணினித் தேதி ({0}), கடைசியாகப் பதிவு செய்யப்பட்ட சோதனைத் தேதியை ({1}) விட முந்தையதாக உள்ளது. கணினித் தேதியில் மாற்றம் செய்யப்பட்டுள்ளது. தயவுசெய்து உடனடியாக உங்கள் மேற்பார்வையாளரிடம் தெரிவிக்கவும்.\n" +
            "செயலி இப்போது மூடப்படும்.\n\n" +
            "SYSTEM DATE HAS BEEN TAMPERED!\n" +
            "The current system date ({0}) is earlier than the last recorded test date ({1}). The system date has been tampered with. Please report to your supervisor immediately.\n" +
            "The application will now close.\n\n" +
            "सिस्टम की तारीख के साथ छेड़छाड़ की गई है!\n" +
            "सिस्टम की मौजूदा तारीख ({0}), पिछली बार दर्ज की गई टेस्ट की तारीख ({1}) से पहले की है। सिस्टम की तारीख के साथ छेड़छाड़ की गई है। कृपया तुरंत अपने सुपरवाइज़र को सूचित करें।\n" +
            "एप्लिकेशन अब बंद हो जाएगा।";

        // Returns false (after showing the warning) when the system date is earlier than the last recorded test date
        public static bool IsSystemDateValid()
        {
            DateTime? lastTestDate = getLastTestDate();
            DateTime today = DateTime.Today;

            if (lastTestDate == null || today >= lastTestDate.Value)
                return true;

            MessageBox.Show(string.Format(message, today.ToString(dateFormat), lastTestDate.Value.ToString(dateFormat)),
                title, MessageBoxButtons.OK, MessageBoxIcon.Error);
            return false;
        }

        // Date part of the latest TESTING_DATA.[DATETIME], or null when nothing has been tested yet
        private static DateTime? getLastTestDate()
        {
            using (OleDbConnection dbCon = new OleDbConnection(Properties.Settings.Default.CLTConnectionString))
            using (var cmd = dbCon.CreateCommand())
            {
                cmd.CommandText = "SELECT MAX([DATETIME]) FROM TESTING_DATA";
                dbCon.Open();
                object result = cmd.ExecuteScalar();
                return result == null || result == DBNull.Value ? (DateTime?)null : Convert.ToDateTime(result).Date;
            }
        }
    }
}
