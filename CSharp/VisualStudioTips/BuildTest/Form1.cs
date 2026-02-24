using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Windows.Forms;
using System.Globalization;

namespace VsTest
{
    public partial class Form1 : Form
    {
        public Form1()
        {
            InitializeComponent();

            VsTest.Properties.Resources.Culture = new CultureInfo("ja-JP");
        }

        private void button1_Click(object sender, EventArgs e)
        {
#if DEBUG
            // Debugで実行時のみ
            MessageBox.Show("DEBUG build");
#else
            // Releaseで実行時のみ
            //This is a pen!
            MessageBox.Show("RELASE build");
#endif

#if SYMBOL1
            // 条件付きコンパイルシンボルの設定次第
            MessageBox.Show("SYMBOL1");
#endif

#if SYMBOL2
            // 条件付きコンパイルシンボルの設定次第
            MessageBox.Show("SYMBOL2");
#endif

        }

        private void button2_Click(object sender, EventArgs e)
        {
            int i = 0;
            int cnt = 0;

            if(cnt == 0)
            {
                i++;
            }
            else
            {
                i--;
            }

        }

        ///// <summary>
        ///// 下限値
        ///// </summary>
        //public T LowerBound { get; private set; }

        //private void button3_Click(object sender, EventArgs e)
        //{
        //    Range r = new Range<T>();

        //}
    }
}
