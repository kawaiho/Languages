using System;
using System.Collections.Generic;
using System.Windows.Forms;
using SQLiteTest.TableModel;

namespace SQLiteTest
{
    public partial class SqlRunForm : Form
    {
        public SqlRunForm()
        {
            InitializeComponent();
            //this.dbNameTextBox.Text = EdgecrossDefinition.DSCIENCE_PATH;
            //this.dbNameTextBox.Text = EdgecrossDefinition.SYSTEM_DB_PATH;
            this.dbNameTextBox.Text = EdgecrossDefinition.PROJECTDB_PATH;

            this.sqlTextBox.Text = "SELECT COUNT(*) FROM {0}";
        }

        private void executeButton_Click(object sender, EventArgs e)
        {
            try
            {
                DBAccess db = new DBAccess(this.dbNameTextBox.Text);

                List<SelectInfo> selectInfoList = db.RunSQL(this.sqlTextBox.Text);

                this.dataGridView1.DataSource = selectInfoList;
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }
    }
}
