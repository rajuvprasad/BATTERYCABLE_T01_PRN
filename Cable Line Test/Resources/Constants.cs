using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace Cable_Line_Test.Resources
{
    internal static class Constants
    {
        public const string machineID = "T01";

        public const string dbConnectionString = @"Provider=Microsoft.ACE.OLEDB.12.0;Data Source=|DataDirectory|\CLT.accdb;Jet OLEDB:Database Password=mypassword; OLE DB Services=-1";

        public static class Messages
        {
            public const string System_Ready = "System is ready for BarCode scanning of Master Battery Cable.";
            public const string Connect_NG_Master = "Please INSERT NG Master Battery Cable of the Selected Part Number";
            public const string Connect_Test_Cable = "Please INSERT Test Battery Cable of the Selected Part Number";
            public const string NG_Master_Pass = "NG Master Cable Test Passed";
            public const string NG_Master_Fail = "NG Master Cable Test Failed";
            public const string Test_Cable_Pass = "Battery Cable Test Passed";
            public const string Test_Cable_Fail = "Battery Cable Test Failed";
            public const string Label_File_Not_Set = "No label file is set for part {0}.\n\nOpen SETTINGS, edit this part and select its PRN file.\nIf no label is needed, select NO_BARCODE_PRINT_FILE.";
            public const string Test_Data_Not_Saved = "Battery Cable Test Passed, but the test data could NOT be saved - label NOT printed";
        }

        // Saved in TESTING_DATA.SCANNED_TEXT / SCAN_RESULT
        public static class LabelScan
        {
            public const string NotRequired = "BARCODE SCAN NOT REQUIRED";
            public const string Failed = "BARCODE SCAN FAILED";
            public const string Skipped = "BARCODE SCAN SKIPPED";
            public const string NotReceived = "BARCODE SCAN NOT RECEIVED";

            public const string ResultOK = "OK";
            public const string ResultNG = "NG";
            public const string ResultNotReceived = "***";
            public const string ResultNA = "NA";

            public const string NG_Title = "Scan NG";
            public const string NG_Message = "Barcode Scan found NG.\nDo NOT fix the Barcode Label to the part.\nPaste it on Production Log Book as NG.";
            public const string NotReceived_Title = "Scan Not Received";
            public const string NotReceived_Message = "Printed label was NOT scanned within 6 seconds.\nDo NOT fix the Barcode Label to the part (if available).\nPaste it on Production Log Book as ***.";
        }

        public static class TestStatus
        {
            public const string Ready = "READY";
            public const string Start = "START";
            public const string Pass = "PASS";
            public const string Fail = "FAIL";
            public const string Changed = "CHANGED";
        }

        public static class LineStatus
        {
            public const string Pass = "PASS";
            public const string Changed = "CHANGED";
            public const String Open = "OPEN";
        }

    }
}
