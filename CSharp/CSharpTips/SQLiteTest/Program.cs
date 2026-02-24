using System;
using System.Collections.Generic;
using System.Linq;
using System.Windows.Forms;

namespace SQLiteTest
{
    static class Program
    {
        /// <summary>
        /// アプリケーションのメイン エントリ ポイントです。
        /// </summary>
        [STAThread]
        static void Main()
        {
            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            Application.Run(new HowToForm());
            //Application.Run(new TableInfoForm());
            //Application.Run(new SqlRunForm());
        }
    }
}
