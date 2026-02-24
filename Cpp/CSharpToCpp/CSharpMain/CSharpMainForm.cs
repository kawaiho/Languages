
using System;
using System.Windows.Forms;

namespace CPlusTest
{
    public partial class CSharpMainForm : Form
    {
        public CSharpMainForm()
        {
            InitializeComponent();
        }

        private void plusButton_Click(object sender, EventArgs e)
        {
            try
            {
                this.resultLabel.Text = "";
                this.plusResultTextBox.Text = "";

                int res = 0;
                int plus1 = Convert.ToInt32(this.plus1TextBox.Text);
                int plus2 = Convert.ToInt32(this.plus2TextBox.Text);
                int plusRes;

                res = CSharpMain.ExecutePlus(plus1, plus2, out plusRes);

                resultLabel.Text = res.ToString();
                if(res == 0)
                {
                    this.plusResultTextBox.Text = plusRes.ToString();
                }
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
            }
        }

        private void combineButton_Click(object sender, EventArgs e)
        {
            try
            {
                this.resultLabel.Text = "";
                this.combineResultTextBox.Text = "";

                int res = 0;
                string text1 = this.combine1TextBox.Text;
                string text2 = this.combine2TextBox.Text;
                string combinedText = string.Empty;

                res = CSharpMain.ExecuteCombine(text1, text2, out combinedText);
                resultLabel.Text = res.ToString();
                if(res == 0)
                {
                    this.combineResultTextBox.Text = combinedText;
                }

            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
            }
        }

        private void pointerResButton_Click(object sender, EventArgs e)
        {
            try
            {
                this.resultLabel.Text = "";

                int[] arr = CSharpMain.ExecuteGetIntPtr();
                this.retArrTextBox.Text = string.Join(",", arr);
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
            }
        }

        private void pointerArgButton_Click(object sender, EventArgs e)
        {
            try
            {
                this.resultLabel.Text = "";
                int[] arr = CSharpMain.ExecuteSetIntPtr();
                this.argArrTextBox.Text = string.Join(",", arr);
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
            }
        }

        private void getStringButton_Click(object sender, EventArgs e)
        {
            try
            {
                this.resultLabel.Text = "";
                this.valueText1.Text = "";

                int res = 0;
                string text1 = string.Empty;

                res = CSharpMain.ExecuteGetString(out text1);

                resultLabel.Text = res.ToString();

                if(0 == res)
                {
                    this.valueText1.Text = text1;
                }
                else
                {
                    return;
                }
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
            }
        }

        private void callBackButton_Click(object sender, EventArgs e)
        {
            try
            {
                CSharpMain.CallBackTest();
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
            }
        }

        private void getWideStringButton_Click(object sender, EventArgs e)
        {
            try
            {
                int res = 0;
                this.resultLabel.Text = "";
                this.valueWideText1.Text = "";
                this.valueWideText2.Text = "";

                string text1 = string.Empty;
                string text2 = string.Empty;

                res = CSharpMain.ExecuteGetWideString(out text1, out text2);

                resultLabel.Text = res.ToString();

                if(0 == res)
                {
                    this.valueWideText1.Text = text1;
                    this.valueWideText2.Text = text2;
                }
                else
                {
                    return;
                }
            }
            catch(Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
            }
        }

        private void testValSetButton_Click(object sender, EventArgs e)
        {
            this.plus1TextBox.Text = "-10";
            this.plus2TextBox.Text = "30";
            this.combine1TextBox.Text = "Abあ1";
            this.combine2TextBox.Text = "cＤ２い";
        }

        private void clearButton_Click(object sender, EventArgs e)
        {
            this.resultLabel.Text = "";

            this.plus1TextBox.Text = "";
            this.plus2TextBox.Text = "";
            this.plusResultTextBox.Text = "";

            this.combine1TextBox.Text = "";
            this.combine2TextBox.Text = "";
            this.combineResultTextBox.Text = "";

            this.retArrTextBox.Text = "";
            this.argArrTextBox.Text = "";

            this.valueText1.Text = "";
            this.valueWideText1.Text = "";
            this.valueWideText2.Text = "";
        }

        private void clearResult()
        {
        }
    }
}
