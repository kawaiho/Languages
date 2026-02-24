namespace CPlusTest
{
    partial class CSharpMainForm
    {
        /// <summary>
        /// 必要なデザイナー変数です。
        /// </summary>
        private System.ComponentModel.IContainer components = null;

        /// <summary>
        /// 使用中のリソースをすべてクリーンアップします。
        /// </summary>
        /// <param name="disposing">マネージ リソースを破棄する場合は true を指定し、その他の場合は false を指定します。</param>
        protected override void Dispose(bool disposing)
        {
            if(disposing && (components != null))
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
            this.plusButton = new System.Windows.Forms.Button();
            this.combineButton = new System.Windows.Forms.Button();
            this.pointerResButton = new System.Windows.Forms.Button();
            this.pointerArgButton = new System.Windows.Forms.Button();
            this.callBackButton = new System.Windows.Forms.Button();
            this.getStringButton = new System.Windows.Forms.Button();
            this.getWideStringButton = new System.Windows.Forms.Button();
            this.valueText1 = new System.Windows.Forms.TextBox();
            this.resultLabel = new System.Windows.Forms.Label();
            this.label5 = new System.Windows.Forms.Label();
            this.plus1TextBox = new System.Windows.Forms.TextBox();
            this.plus2TextBox = new System.Windows.Forms.TextBox();
            this.label2 = new System.Windows.Forms.Label();
            this.label3 = new System.Windows.Forms.Label();
            this.plusResultTextBox = new System.Windows.Forms.TextBox();
            this.combineResultTextBox = new System.Windows.Forms.TextBox();
            this.label4 = new System.Windows.Forms.Label();
            this.label7 = new System.Windows.Forms.Label();
            this.combine2TextBox = new System.Windows.Forms.TextBox();
            this.combine1TextBox = new System.Windows.Forms.TextBox();
            this.testValSetButton = new System.Windows.Forms.Button();
            this.valueWideText2 = new System.Windows.Forms.TextBox();
            this.valueWideText1 = new System.Windows.Forms.TextBox();
            this.clearButton = new System.Windows.Forms.Button();
            this.retArrTextBox = new System.Windows.Forms.TextBox();
            this.argArrTextBox = new System.Windows.Forms.TextBox();
            this.SuspendLayout();
            // 
            // plusButton
            // 
            this.plusButton.Location = new System.Drawing.Point(38, 27);
            this.plusButton.Name = "plusButton";
            this.plusButton.Size = new System.Drawing.Size(113, 23);
            this.plusButton.TabIndex = 1;
            this.plusButton.Text = "加算";
            this.plusButton.UseVisualStyleBackColor = true;
            this.plusButton.Click += new System.EventHandler(this.plusButton_Click);
            // 
            // combineButton
            // 
            this.combineButton.Location = new System.Drawing.Point(38, 56);
            this.combineButton.Name = "combineButton";
            this.combineButton.Size = new System.Drawing.Size(113, 23);
            this.combineButton.TabIndex = 2;
            this.combineButton.Text = "文字列結合";
            this.combineButton.UseVisualStyleBackColor = true;
            this.combineButton.Click += new System.EventHandler(this.combineButton_Click);
            // 
            // pointerResButton
            // 
            this.pointerResButton.Location = new System.Drawing.Point(38, 85);
            this.pointerResButton.Name = "pointerResButton";
            this.pointerResButton.Size = new System.Drawing.Size(113, 23);
            this.pointerResButton.TabIndex = 3;
            this.pointerResButton.Text = "戻り値がポインタ";
            this.pointerResButton.UseVisualStyleBackColor = true;
            this.pointerResButton.Click += new System.EventHandler(this.pointerResButton_Click);
            // 
            // pointerArgButton
            // 
            this.pointerArgButton.Location = new System.Drawing.Point(38, 114);
            this.pointerArgButton.Name = "pointerArgButton";
            this.pointerArgButton.Size = new System.Drawing.Size(113, 23);
            this.pointerArgButton.TabIndex = 4;
            this.pointerArgButton.Text = "引数がポインタ";
            this.pointerArgButton.UseVisualStyleBackColor = true;
            this.pointerArgButton.Click += new System.EventHandler(this.pointerArgButton_Click);
            // 
            // callBackButton
            // 
            this.callBackButton.Location = new System.Drawing.Point(38, 201);
            this.callBackButton.Name = "callBackButton";
            this.callBackButton.Size = new System.Drawing.Size(113, 23);
            this.callBackButton.TabIndex = 5;
            this.callBackButton.Text = "コールバック";
            this.callBackButton.UseVisualStyleBackColor = true;
            this.callBackButton.Click += new System.EventHandler(this.callBackButton_Click);
            // 
            // getStringButton
            // 
            this.getStringButton.Location = new System.Drawing.Point(38, 143);
            this.getStringButton.Name = "getStringButton";
            this.getStringButton.Size = new System.Drawing.Size(113, 23);
            this.getStringButton.TabIndex = 6;
            this.getStringButton.Text = "文字列の取得";
            this.getStringButton.UseVisualStyleBackColor = true;
            this.getStringButton.Click += new System.EventHandler(this.getStringButton_Click);
            // 
            // getWideStringButton
            // 
            this.getWideStringButton.Location = new System.Drawing.Point(38, 172);
            this.getWideStringButton.Name = "getWideStringButton";
            this.getWideStringButton.Size = new System.Drawing.Size(113, 23);
            this.getWideStringButton.TabIndex = 7;
            this.getWideStringButton.Text = "全角文字列の取得";
            this.getWideStringButton.UseVisualStyleBackColor = true;
            this.getWideStringButton.Click += new System.EventHandler(this.getWideStringButton_Click);
            // 
            // valueText1
            // 
            this.valueText1.Location = new System.Drawing.Point(176, 145);
            this.valueText1.Name = "valueText1";
            this.valueText1.Size = new System.Drawing.Size(165, 19);
            this.valueText1.TabIndex = 23;
            // 
            // resultLabel
            // 
            this.resultLabel.BorderStyle = System.Windows.Forms.BorderStyle.FixedSingle;
            this.resultLabel.Location = new System.Drawing.Point(176, 247);
            this.resultLabel.Name = "resultLabel";
            this.resultLabel.Size = new System.Drawing.Size(99, 23);
            this.resultLabel.TabIndex = 22;
            this.resultLabel.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;
            // 
            // label5
            // 
            this.label5.Location = new System.Drawing.Point(39, 247);
            this.label5.Name = "label5";
            this.label5.Size = new System.Drawing.Size(131, 23);
            this.label5.TabIndex = 24;
            this.label5.Text = "実行結果：";
            this.label5.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;
            // 
            // plus1TextBox
            // 
            this.plus1TextBox.Location = new System.Drawing.Point(176, 31);
            this.plus1TextBox.Name = "plus1TextBox";
            this.plus1TextBox.Size = new System.Drawing.Size(73, 19);
            this.plus1TextBox.TabIndex = 28;
            // 
            // plus2TextBox
            // 
            this.plus2TextBox.Location = new System.Drawing.Point(281, 31);
            this.plus2TextBox.Name = "plus2TextBox";
            this.plus2TextBox.Size = new System.Drawing.Size(73, 19);
            this.plus2TextBox.TabIndex = 29;
            // 
            // label2
            // 
            this.label2.Location = new System.Drawing.Point(256, 31);
            this.label2.Name = "label2";
            this.label2.Size = new System.Drawing.Size(19, 19);
            this.label2.TabIndex = 30;
            this.label2.Text = "＋";
            this.label2.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;
            // 
            // label3
            // 
            this.label3.Location = new System.Drawing.Point(360, 31);
            this.label3.Name = "label3";
            this.label3.Size = new System.Drawing.Size(19, 19);
            this.label3.TabIndex = 31;
            this.label3.Text = "＝";
            this.label3.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;
            // 
            // plusResultTextBox
            // 
            this.plusResultTextBox.Location = new System.Drawing.Point(385, 31);
            this.plusResultTextBox.Name = "plusResultTextBox";
            this.plusResultTextBox.Size = new System.Drawing.Size(73, 19);
            this.plusResultTextBox.TabIndex = 32;
            // 
            // combineResultTextBox
            // 
            this.combineResultTextBox.Location = new System.Drawing.Point(385, 60);
            this.combineResultTextBox.Name = "combineResultTextBox";
            this.combineResultTextBox.Size = new System.Drawing.Size(73, 19);
            this.combineResultTextBox.TabIndex = 37;
            // 
            // label4
            // 
            this.label4.Location = new System.Drawing.Point(360, 60);
            this.label4.Name = "label4";
            this.label4.Size = new System.Drawing.Size(19, 19);
            this.label4.TabIndex = 36;
            this.label4.Text = "＝";
            this.label4.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;
            // 
            // label7
            // 
            this.label7.Location = new System.Drawing.Point(256, 60);
            this.label7.Name = "label7";
            this.label7.Size = new System.Drawing.Size(19, 19);
            this.label7.TabIndex = 35;
            this.label7.Text = "＋";
            this.label7.TextAlign = System.Drawing.ContentAlignment.MiddleLeft;
            // 
            // combine2TextBox
            // 
            this.combine2TextBox.Location = new System.Drawing.Point(281, 60);
            this.combine2TextBox.Name = "combine2TextBox";
            this.combine2TextBox.Size = new System.Drawing.Size(73, 19);
            this.combine2TextBox.TabIndex = 34;
            // 
            // combine1TextBox
            // 
            this.combine1TextBox.Location = new System.Drawing.Point(176, 60);
            this.combine1TextBox.Name = "combine1TextBox";
            this.combine1TextBox.Size = new System.Drawing.Size(73, 19);
            this.combine1TextBox.TabIndex = 33;
            // 
            // testValSetButton
            // 
            this.testValSetButton.Location = new System.Drawing.Point(41, 298);
            this.testValSetButton.Name = "testValSetButton";
            this.testValSetButton.Size = new System.Drawing.Size(113, 23);
            this.testValSetButton.TabIndex = 38;
            this.testValSetButton.Text = "テスト文字列セット";
            this.testValSetButton.UseVisualStyleBackColor = true;
            this.testValSetButton.Click += new System.EventHandler(this.testValSetButton_Click);
            // 
            // valueWideText2
            // 
            this.valueWideText2.Location = new System.Drawing.Point(347, 174);
            this.valueWideText2.Name = "valueWideText2";
            this.valueWideText2.Size = new System.Drawing.Size(165, 19);
            this.valueWideText2.TabIndex = 40;
            // 
            // valueWideText1
            // 
            this.valueWideText1.Location = new System.Drawing.Point(176, 174);
            this.valueWideText1.Name = "valueWideText1";
            this.valueWideText1.Size = new System.Drawing.Size(165, 19);
            this.valueWideText1.TabIndex = 39;
            // 
            // clearButton
            // 
            this.clearButton.Location = new System.Drawing.Point(162, 298);
            this.clearButton.Name = "clearButton";
            this.clearButton.Size = new System.Drawing.Size(113, 23);
            this.clearButton.TabIndex = 41;
            this.clearButton.Text = "クリア";
            this.clearButton.UseVisualStyleBackColor = true;
            this.clearButton.Click += new System.EventHandler(this.clearButton_Click);
            // 
            // retArrTextBox
            // 
            this.retArrTextBox.Location = new System.Drawing.Point(176, 87);
            this.retArrTextBox.Name = "retArrTextBox";
            this.retArrTextBox.Size = new System.Drawing.Size(282, 19);
            this.retArrTextBox.TabIndex = 42;
            // 
            // argArrTextBox
            // 
            this.argArrTextBox.Location = new System.Drawing.Point(176, 116);
            this.argArrTextBox.Name = "argArrTextBox";
            this.argArrTextBox.Size = new System.Drawing.Size(282, 19);
            this.argArrTextBox.TabIndex = 43;
            // 
            // CSharpMainForm
            // 
            this.AutoScaleDimensions = new System.Drawing.SizeF(6F, 12F);
            this.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font;
            this.ClientSize = new System.Drawing.Size(530, 348);
            this.Controls.Add(this.argArrTextBox);
            this.Controls.Add(this.retArrTextBox);
            this.Controls.Add(this.clearButton);
            this.Controls.Add(this.valueWideText2);
            this.Controls.Add(this.valueWideText1);
            this.Controls.Add(this.testValSetButton);
            this.Controls.Add(this.combineResultTextBox);
            this.Controls.Add(this.label4);
            this.Controls.Add(this.label7);
            this.Controls.Add(this.combine2TextBox);
            this.Controls.Add(this.combine1TextBox);
            this.Controls.Add(this.plusResultTextBox);
            this.Controls.Add(this.label3);
            this.Controls.Add(this.label2);
            this.Controls.Add(this.plus2TextBox);
            this.Controls.Add(this.plus1TextBox);
            this.Controls.Add(this.valueText1);
            this.Controls.Add(this.resultLabel);
            this.Controls.Add(this.label5);
            this.Controls.Add(this.getWideStringButton);
            this.Controls.Add(this.getStringButton);
            this.Controls.Add(this.callBackButton);
            this.Controls.Add(this.pointerArgButton);
            this.Controls.Add(this.pointerResButton);
            this.Controls.Add(this.combineButton);
            this.Controls.Add(this.plusButton);
            this.Name = "CSharpMainForm";
            this.Text = "CSPPlusTestForm";
            this.ResumeLayout(false);
            this.PerformLayout();

        }

        #endregion
        private System.Windows.Forms.Button plusButton;
        private System.Windows.Forms.Button combineButton;
        private System.Windows.Forms.Button pointerResButton;
        private System.Windows.Forms.Button pointerArgButton;
        private System.Windows.Forms.Button callBackButton;
        private System.Windows.Forms.Button getStringButton;
        private System.Windows.Forms.Button getWideStringButton;
        private System.Windows.Forms.TextBox valueText1;
        private System.Windows.Forms.Label resultLabel;
        private System.Windows.Forms.Label label5;
        private System.Windows.Forms.TextBox plus1TextBox;
        private System.Windows.Forms.TextBox plus2TextBox;
        private System.Windows.Forms.Label label2;
        private System.Windows.Forms.Label label3;
        private System.Windows.Forms.TextBox plusResultTextBox;
        private System.Windows.Forms.TextBox combineResultTextBox;
        private System.Windows.Forms.Label label4;
        private System.Windows.Forms.Label label7;
        private System.Windows.Forms.TextBox combine2TextBox;
        private System.Windows.Forms.TextBox combine1TextBox;
        private System.Windows.Forms.Button testValSetButton;
        private System.Windows.Forms.TextBox valueWideText2;
        private System.Windows.Forms.TextBox valueWideText1;
        private System.Windows.Forms.Button clearButton;
        private System.Windows.Forms.TextBox retArrTextBox;
        private System.Windows.Forms.TextBox argArrTextBox;
    }
}

