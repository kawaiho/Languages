using System;
using System.Collections;
using System.Collections.Generic;
using System.ComponentModel;
using System.Data;
using System.Drawing;
using System.Linq;
using System.Text;
using System.Threading.Tasks;
using System.Windows.Forms;
using System.Net;
using System.Security.Principal;
using System.Threading;
using System.Text.RegularExpressions;
using System.Globalization;
using System.Reflection;
using System.Reflection.Emit;
using System.Diagnostics;

namespace WindowsFormsApplication1
{
    public partial class Form1 : Form
    {
        public Form1()
        {
            InitializeComponent();
        }

        private void button1_Click(object sender, EventArgs e)
        {
            MessageBox.Show(Properties.Resources.Morning);
        }

        private void jpRadioButton_CheckedChanged(object sender, EventArgs e)
        {
            if (this.jpRadioButton.Checked)
            {
                Properties.Resources.Culture = new CultureInfo("ja-JP");
            }
            else if (this.enRadioButton.Checked)
            {
                Properties.Resources.Culture = new CultureInfo("en-US");
            }
        }
    
    }
}