namespace WindowsFormsApplication1
{
    partial class Form1
    {
        /// <summary>
        /// 必要なデザイナー変数です。
        /// </summary>
        private System.ComponentModel.IContainer components = null;

        /// <summary>
        /// 使用中のリソースをすべてクリーンアップします。
        /// </summary>
        /// <param name="disposing">マネージ リソースが破棄される場合 true、破棄されない場合は false です。</param>
        protected override void Dispose(bool disposing)
        {
            if (disposing && (components != null))
            {
                components.Dispose();
            }
            base.Dispose(disposing);
        }

        #region Windows フォーム デザイナーで生成されたコード

        /// <summary>
        /// デザイナー サポートに必要なメソッドです。このメソッドの内容を
        /// コード エディターで変更しないでください。
        /// </summary>
        private void InitializeComponent()
        {
            this.jpRadioButton = new System.Windows.Forms.RadioButton();
            this.enRadioButton = new System.Windows.Forms.RadioButton();
            this.button1 = new System.Windows.Forms.Button();
            this.label2 = new System.Windows.Forms.Label();
            this.SuspendLayout();
            // 
            // jpRadioButton
            // 
            this.jpRadioButton.AutoSize = true;
            this.jpRadioButton.Checked = true;
            this.jpRadioButton.ImeMode = System.Windows.Forms.ImeMode.NoControl;
            this.jpRadioButton.Location = new System.Drawing.Point(158, 38);
            this.jpRadioButton.Name = "jpRadioButton";
            this.jpRadioButton.Size = new System.Drawing.Size(59, 16);
            this.jpRadioButton.TabIndex = 13;
            this.jpRadioButton.TabStop = true;
            this.jpRadioButton.Text = "日本語";
            this.jpRadioButton.UseVisualStyleBackColor = true;
            this.jpRadioButton.CheckedChanged += new System.EventHandler(this.jpRadioButton_CheckedChanged);
            // 
            // enRadioButton
            // 
            this.enRadioButton.AutoSize = true;
            this.enRadioButton.ImeMode = System.Windows.Forms.ImeMode.NoControl;
            this.enRadioButton.Location = new System.Drawing.Point(232, 38);
            this.enRadioButton.Name = "enRadioButton";
            this.enRadioButton.Size = new System.Drawing.Size(47, 16);
            this.enRadioButton.TabIndex = 12;
            this.enRadioButton.Text = "英語";
            this.enRadioButton.UseVisualStyleBackColor = true;
            this.enRadioButton.CheckedChanged += new System.EventHandler(this.jpRadioButton_CheckedChanged);
            // 
            // button1
            // 
            this.button1.Font = new System.Drawing.Font("MS UI Gothic", 9F, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, ((byte)(128)));
            this.button1.ImeMode = System.Windows.Forms.ImeMode.NoControl;
            this.button1.Location = new System.Drawing.Point(39, 84);
            this.button1.Name = "button1";
            this.button1.Size = new System.Drawing.Size(75, 23);
            this.button1.TabIndex = 11;
            this.button1.Text = "あいさつ";
            this.button1.UseVisualStyleBackColor = true;
            this.button1.Click += new System.EventHandler(this.button1_Click);
            // 
            // label2
            // 
            this.label2.ImeMode = System.Windows.Forms.ImeMode.NoControl;
            this.label2.Location = new System.Drawing.Point(37, 35);
            this.label2.Name = "label2";
            this.label2.Size = new System.Drawing.Size(102, 23);
            this.label2.TabIndex = 10;
            this.label2.Text = "リソースの言語";
            this.label2.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;
            // 
            // Form1
            // 
            this.AutoScaleDimensions = new System.Drawing.SizeF(6F, 12F);
            this.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font;
            this.ClientSize = new System.Drawing.Size(355, 280);
            this.Controls.Add(this.jpRadioButton);
            this.Controls.Add(this.enRadioButton);
            this.Controls.Add(this.button1);
            this.Controls.Add(this.label2);
            this.Name = "Form1";
            this.Text = "Form1";
            this.ResumeLayout(false);
            this.PerformLayout();

        }

        #endregion

        private System.Windows.Forms.RadioButton jpRadioButton;
        private System.Windows.Forms.RadioButton enRadioButton;
        private System.Windows.Forms.Button button1;
        private System.Windows.Forms.Label label2;

    }
}

