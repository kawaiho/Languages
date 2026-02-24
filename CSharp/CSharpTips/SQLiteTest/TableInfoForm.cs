using System;
using System.Collections.Generic;
using System.Windows.Forms;
using SQLiteTest.TableModel;

namespace SQLiteTest
{
    public partial class TableInfoForm : Form
    {

        public TableInfoForm()
        {
            InitializeComponent();

            this.dbNameTextBox.Text = EdgecrossDefinition.DSCIENCE_PATH;
            //this.dbNameTextBox.Text = EdgecrossDefinition.SYSTEM_DB_PATH;
        }

        private void getDBInfoButton_Click(object sender, EventArgs e)
        {
            try
            {
                DBAccess db = new DBAccess(this.dbNameTextBox.Text);

                List<TableInfo> tableInfoList = db.SelectDBInfo();

                this.dataGridView3.DataSource = tableInfoList;
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }
    }
}
