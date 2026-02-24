namespace EntityClassCodeGenerator
{
    partial class EntityClassCodeGeneratorForm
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
            this.cboSchema = new System.Windows.Forms.ComboBox();
            this.cboEntity = new System.Windows.Forms.ComboBox();
            this.rdoTable = new System.Windows.Forms.RadioButton();
            this.rdoView = new System.Windows.Forms.RadioButton();
            this.rdoBoth = new System.Windows.Forms.RadioButton();
            this.txtClassName = new System.Windows.Forms.TextBox();
            this.chkPublic = new System.Windows.Forms.CheckBox();
            this.chkPrivateSet = new System.Windows.Forms.CheckBox();
            this.chkComment = new System.Windows.Forms.CheckBox();
            this.btnCreate = new System.Windows.Forms.Button();
            this.btnCopy = new System.Windows.Forms.Button();
            this.label1 = new System.Windows.Forms.Label();
            this.label2 = new System.Windows.Forms.Label();
            this.label3 = new System.Windows.Forms.Label();
            this.label4 = new System.Windows.Forms.Label();
            this.label5 = new System.Windows.Forms.Label();
            this.txtEntityClassCode = new System.Windows.Forms.TextBox();
            this.label6 = new System.Windows.Forms.Label();
            this.grpObjectType = new System.Windows.Forms.GroupBox();
            this.rdoVB = new System.Windows.Forms.RadioButton();
            this.rdoCSharp = new System.Windows.Forms.RadioButton();
            this.chkIniString = new System.Windows.Forms.CheckBox();
            this.grpLng = new System.Windows.Forms.GroupBox();
            this.grpSource = new System.Windows.Forms.GroupBox();
            this.rdoSQL = new System.Windows.Forms.RadioButton();
            this.rdoObject = new System.Windows.Forms.RadioButton();
            this.label7 = new System.Windows.Forms.Label();
            this.txtSQL = new System.Windows.Forms.TextBox();
            this.chkReturnLine = new System.Windows.Forms.CheckBox();
            this.grpDB = new System.Windows.Forms.GroupBox();
            this.rdoOracle = new System.Windows.Forms.RadioButton();
            this.rdoSQLServer = new System.Windows.Forms.RadioButton();
            this.label9 = new System.Windows.Forms.Label();
            this.grpObject = new System.Windows.Forms.GroupBox();
            this.label8 = new System.Windows.Forms.Label();
            this.chkNull = new System.Windows.Forms.CheckBox();
            this.grpObjectType.SuspendLayout();
            this.grpLng.SuspendLayout();
            this.grpSource.SuspendLayout();
            this.grpDB.SuspendLayout();
            this.grpObject.SuspendLayout();
            this.SuspendLayout();
            // 
            // cboSchema
            // 
            this.cboSchema.FormattingEnabled = true;
            this.cboSchema.Location = new System.Drawing.Point(129, 31);
            this.cboSchema.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.cboSchema.Name = "cboSchema";
            this.cboSchema.Size = new System.Drawing.Size(220, 26);
            this.cboSchema.TabIndex = 2;
            // 
            // cboEntity
            // 
            this.cboEntity.FormattingEnabled = true;
            this.cboEntity.Location = new System.Drawing.Point(129, 110);
            this.cboEntity.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.cboEntity.Name = "cboEntity";
            this.cboEntity.Size = new System.Drawing.Size(220, 26);
            this.cboEntity.TabIndex = 4;
            // 
            // rdoTable
            // 
            this.rdoTable.AutoSize = true;
            this.rdoTable.Location = new System.Drawing.Point(9, 18);
            this.rdoTable.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoTable.Name = "rdoTable";
            this.rdoTable.Size = new System.Drawing.Size(74, 22);
            this.rdoTable.TabIndex = 0;
            this.rdoTable.TabStop = true;
            this.rdoTable.Text = "テーブル";
            this.rdoTable.UseVisualStyleBackColor = true;
            // 
            // rdoView
            // 
            this.rdoView.AutoSize = true;
            this.rdoView.Location = new System.Drawing.Point(89, 18);
            this.rdoView.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoView.Name = "rdoView";
            this.rdoView.Size = new System.Drawing.Size(62, 22);
            this.rdoView.TabIndex = 1;
            this.rdoView.TabStop = true;
            this.rdoView.Text = "ビュー";
            this.rdoView.UseVisualStyleBackColor = true;
            // 
            // rdoBoth
            // 
            this.rdoBoth.AutoSize = true;
            this.rdoBoth.Location = new System.Drawing.Point(157, 18);
            this.rdoBoth.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoBoth.Name = "rdoBoth";
            this.rdoBoth.Size = new System.Drawing.Size(50, 22);
            this.rdoBoth.TabIndex = 2;
            this.rdoBoth.TabStop = true;
            this.rdoBoth.Text = "両方";
            this.rdoBoth.UseVisualStyleBackColor = true;
            // 
            // txtClassName
            // 
            this.txtClassName.Location = new System.Drawing.Point(536, 258);
            this.txtClassName.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.txtClassName.Name = "txtClassName";
            this.txtClassName.Size = new System.Drawing.Size(269, 25);
            this.txtClassName.TabIndex = 6;
            // 
            // chkPublic
            // 
            this.chkPublic.AutoSize = true;
            this.chkPublic.Location = new System.Drawing.Point(105, 299);
            this.chkPublic.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.chkPublic.Name = "chkPublic";
            this.chkPublic.Size = new System.Drawing.Size(240, 22);
            this.chkPublic.TabIndex = 7;
            this.chkPublic.Text = "クラスのアクセス修飾子をPublicにする";
            this.chkPublic.UseVisualStyleBackColor = true;
            // 
            // chkPrivateSet
            // 
            this.chkPrivateSet.AutoSize = true;
            this.chkPrivateSet.Location = new System.Drawing.Point(105, 329);
            this.chkPrivateSet.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.chkPrivateSet.Name = "chkPrivateSet";
            this.chkPrivateSet.Size = new System.Drawing.Size(392, 22);
            this.chkPrivateSet.TabIndex = 9;
            this.chkPrivateSet.Text = "プロパティを読み取り専用にする (setアクセサーをprivateにする) ";
            this.chkPrivateSet.UseVisualStyleBackColor = true;
            // 
            // chkComment
            // 
            this.chkComment.AutoSize = true;
            this.chkComment.Location = new System.Drawing.Point(362, 299);
            this.chkComment.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.chkComment.Name = "chkComment";
            this.chkComment.Size = new System.Drawing.Size(172, 22);
            this.chkComment.TabIndex = 8;
            this.chkComment.Text = "コメント用XMLを出力する";
            this.chkComment.UseVisualStyleBackColor = true;
            // 
            // btnCreate
            // 
            this.btnCreate.Location = new System.Drawing.Point(586, 337);
            this.btnCreate.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.btnCreate.Name = "btnCreate";
            this.btnCreate.Size = new System.Drawing.Size(106, 44);
            this.btnCreate.TabIndex = 12;
            this.btnCreate.Text = "作成";
            this.btnCreate.UseVisualStyleBackColor = true;
            // 
            // btnCopy
            // 
            this.btnCopy.Location = new System.Drawing.Point(698, 337);
            this.btnCopy.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.btnCopy.Name = "btnCopy";
            this.btnCopy.Size = new System.Drawing.Size(106, 44);
            this.btnCopy.TabIndex = 13;
            this.btnCopy.Text = "コピー";
            this.btnCopy.UseVisualStyleBackColor = true;
            // 
            // label1
            // 
            this.label1.AutoSize = true;
            this.label1.Location = new System.Drawing.Point(15, 34);
            this.label1.Name = "label1";
            this.label1.Size = new System.Drawing.Size(61, 18);
            this.label1.TabIndex = 13;
            this.label1.Text = "スキーマ:";
            // 
            // label2
            // 
            this.label2.AutoSize = true;
            this.label2.Location = new System.Drawing.Point(15, 114);
            this.label2.Name = "label2";
            this.label2.Size = new System.Drawing.Size(109, 18);
            this.label2.TabIndex = 14;
            this.label2.Text = "テーブル／ビュー:";
            // 
            // label3
            // 
            this.label3.AutoSize = true;
            this.label3.Location = new System.Drawing.Point(21, 300);
            this.label3.Name = "label3";
            this.label3.Size = new System.Drawing.Size(73, 18);
            this.label3.TabIndex = 15;
            this.label3.Text = "オプション:";
            // 
            // label4
            // 
            this.label4.AutoSize = true;
            this.label4.Location = new System.Drawing.Point(15, 73);
            this.label4.Name = "label4";
            this.label4.Size = new System.Drawing.Size(85, 18);
            this.label4.TabIndex = 16;
            this.label4.Text = "オブジェクト:";
            // 
            // label5
            // 
            this.label5.AutoSize = true;
            this.label5.Location = new System.Drawing.Point(473, 262);
            this.label5.Name = "label5";
            this.label5.Size = new System.Drawing.Size(61, 18);
            this.label5.TabIndex = 17;
            this.label5.Text = "クラス名:";
            // 
            // txtEntityClassCode
            // 
            this.txtEntityClassCode.Location = new System.Drawing.Point(24, 420);
            this.txtEntityClassCode.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.txtEntityClassCode.Multiline = true;
            this.txtEntityClassCode.Name = "txtEntityClassCode";
            this.txtEntityClassCode.ScrollBars = System.Windows.Forms.ScrollBars.Both;
            this.txtEntityClassCode.Size = new System.Drawing.Size(781, 228);
            this.txtEntityClassCode.TabIndex = 14;
            this.txtEntityClassCode.TabStop = false;
            // 
            // label6
            // 
            this.label6.AutoSize = true;
            this.label6.Location = new System.Drawing.Point(21, 25);
            this.label6.Name = "label6";
            this.label6.Size = new System.Drawing.Size(37, 18);
            this.label6.TabIndex = 19;
            this.label6.Text = "言語:";
            // 
            // grpObjectType
            // 
            this.grpObjectType.Controls.Add(this.rdoTable);
            this.grpObjectType.Controls.Add(this.rdoView);
            this.grpObjectType.Controls.Add(this.rdoBoth);
            this.grpObjectType.Location = new System.Drawing.Point(129, 53);
            this.grpObjectType.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpObjectType.Name = "grpObjectType";
            this.grpObjectType.Padding = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpObjectType.Size = new System.Drawing.Size(220, 50);
            this.grpObjectType.TabIndex = 3;
            this.grpObjectType.TabStop = false;
            // 
            // rdoVB
            // 
            this.rdoVB.AutoSize = true;
            this.rdoVB.Location = new System.Drawing.Point(19, 20);
            this.rdoVB.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoVB.Name = "rdoVB";
            this.rdoVB.Size = new System.Drawing.Size(67, 22);
            this.rdoVB.TabIndex = 1;
            this.rdoVB.TabStop = true;
            this.rdoVB.Text = "VB.Net";
            this.rdoVB.UseVisualStyleBackColor = true;
            // 
            // rdoCSharp
            // 
            this.rdoCSharp.AutoSize = true;
            this.rdoCSharp.Location = new System.Drawing.Point(122, 20);
            this.rdoCSharp.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoCSharp.Name = "rdoCSharp";
            this.rdoCSharp.Size = new System.Drawing.Size(44, 22);
            this.rdoCSharp.TabIndex = 0;
            this.rdoCSharp.TabStop = true;
            this.rdoCSharp.Text = "C#";
            this.rdoCSharp.UseVisualStyleBackColor = true;
            // 
            // chkIniString
            // 
            this.chkIniString.AutoSize = true;
            this.chkIniString.Location = new System.Drawing.Point(105, 359);
            this.chkIniString.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.chkIniString.Name = "chkIniString";
            this.chkIniString.Size = new System.Drawing.Size(146, 22);
            this.chkIniString.TabIndex = 10;
            this.chkIniString.Text = "String型は初期化する";
            this.chkIniString.UseVisualStyleBackColor = true;
            // 
            // grpLng
            // 
            this.grpLng.Controls.Add(this.rdoVB);
            this.grpLng.Controls.Add(this.rdoCSharp);
            this.grpLng.Location = new System.Drawing.Point(105, 4);
            this.grpLng.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpLng.Name = "grpLng";
            this.grpLng.Padding = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpLng.Size = new System.Drawing.Size(223, 50);
            this.grpLng.TabIndex = 0;
            this.grpLng.TabStop = false;
            // 
            // grpSource
            // 
            this.grpSource.Controls.Add(this.rdoSQL);
            this.grpSource.Controls.Add(this.rdoObject);
            this.grpSource.Location = new System.Drawing.Point(105, 54);
            this.grpSource.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpSource.Name = "grpSource";
            this.grpSource.Padding = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpSource.Size = new System.Drawing.Size(223, 49);
            this.grpSource.TabIndex = 2;
            this.grpSource.TabStop = false;
            // 
            // rdoSQL
            // 
            this.rdoSQL.AutoSize = true;
            this.rdoSQL.Location = new System.Drawing.Point(122, 18);
            this.rdoSQL.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoSQL.Name = "rdoSQL";
            this.rdoSQL.Size = new System.Drawing.Size(50, 22);
            this.rdoSQL.TabIndex = 1;
            this.rdoSQL.TabStop = true;
            this.rdoSQL.Text = "SQL";
            this.rdoSQL.UseVisualStyleBackColor = true;
            // 
            // rdoObject
            // 
            this.rdoObject.AutoSize = true;
            this.rdoObject.Location = new System.Drawing.Point(19, 18);
            this.rdoObject.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoObject.Name = "rdoObject";
            this.rdoObject.Size = new System.Drawing.Size(98, 22);
            this.rdoObject.TabIndex = 0;
            this.rdoObject.TabStop = true;
            this.rdoObject.Text = "オブジェクト";
            this.rdoObject.UseVisualStyleBackColor = true;
            // 
            // label7
            // 
            this.label7.AutoSize = true;
            this.label7.Location = new System.Drawing.Point(21, 75);
            this.label7.Name = "label7";
            this.label7.Size = new System.Drawing.Size(49, 18);
            this.label7.TabIndex = 26;
            this.label7.Text = "作成元:";
            // 
            // txtSQL
            // 
            this.txtSQL.Font = new System.Drawing.Font("メイリオ", 9F);
            this.txtSQL.Location = new System.Drawing.Point(473, 134);
            this.txtSQL.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.txtSQL.Multiline = true;
            this.txtSQL.Name = "txtSQL";
            this.txtSQL.ScrollBars = System.Windows.Forms.ScrollBars.Both;
            this.txtSQL.Size = new System.Drawing.Size(332, 120);
            this.txtSQL.TabIndex = 5;
            this.txtSQL.TabStop = false;
            // 
            // chkReturnLine
            // 
            this.chkReturnLine.AutoSize = true;
            this.chkReturnLine.Location = new System.Drawing.Point(270, 359);
            this.chkReturnLine.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.chkReturnLine.Name = "chkReturnLine";
            this.chkReturnLine.Size = new System.Drawing.Size(183, 22);
            this.chkReturnLine.TabIndex = 11;
            this.chkReturnLine.Text = "プロパティ間に改行を入れる";
            this.chkReturnLine.UseVisualStyleBackColor = true;
            // 
            // grpDB
            // 
            this.grpDB.Controls.Add(this.rdoOracle);
            this.grpDB.Controls.Add(this.rdoSQLServer);
            this.grpDB.Location = new System.Drawing.Point(413, 4);
            this.grpDB.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpDB.Name = "grpDB";
            this.grpDB.Padding = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.grpDB.Size = new System.Drawing.Size(223, 50);
            this.grpDB.TabIndex = 1;
            this.grpDB.TabStop = false;
            // 
            // rdoOracle
            // 
            this.rdoOracle.AutoSize = true;
            this.rdoOracle.Location = new System.Drawing.Point(123, 17);
            this.rdoOracle.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoOracle.Name = "rdoOracle";
            this.rdoOracle.Size = new System.Drawing.Size(63, 22);
            this.rdoOracle.TabIndex = 1;
            this.rdoOracle.TabStop = true;
            this.rdoOracle.Text = "Oracle";
            this.rdoOracle.UseVisualStyleBackColor = true;
            // 
            // rdoSQLServer
            // 
            this.rdoSQLServer.AutoSize = true;
            this.rdoSQLServer.Location = new System.Drawing.Point(19, 18);
            this.rdoSQLServer.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.rdoSQLServer.Name = "rdoSQLServer";
            this.rdoSQLServer.Size = new System.Drawing.Size(89, 22);
            this.rdoSQLServer.TabIndex = 0;
            this.rdoSQLServer.TabStop = true;
            this.rdoSQLServer.Text = "SQLServer";
            this.rdoSQLServer.UseVisualStyleBackColor = true;
            // 
            // label9
            // 
            this.label9.AutoSize = true;
            this.label9.Location = new System.Drawing.Point(357, 25);
            this.label9.Name = "label9";
            this.label9.Size = new System.Drawing.Size(30, 18);
            this.label9.TabIndex = 21;
            this.label9.Text = "DB:";
            // 
            // grpObject
            // 
            this.grpObject.Controls.Add(this.label1);
            this.grpObject.Controls.Add(this.cboSchema);
            this.grpObject.Controls.Add(this.cboEntity);
            this.grpObject.Controls.Add(this.label2);
            this.grpObject.Controls.Add(this.label4);
            this.grpObject.Controls.Add(this.grpObjectType);
            this.grpObject.Location = new System.Drawing.Point(105, 112);
            this.grpObject.Name = "grpObject";
            this.grpObject.Size = new System.Drawing.Size(362, 171);
            this.grpObject.TabIndex = 3;
            this.grpObject.TabStop = false;
            this.grpObject.Text = "オブジェクトから作成";
            // 
            // label8
            // 
            this.label8.AutoSize = true;
            this.label8.Location = new System.Drawing.Point(474, 112);
            this.label8.Name = "label8";
            this.label8.Size = new System.Drawing.Size(80, 18);
            this.label8.TabIndex = 4;
            this.label8.Text = "SQLから作成";
            // 
            // chkNull
            // 
            this.chkNull.AutoSize = true;
            this.chkNull.Location = new System.Drawing.Point(105, 390);
            this.chkNull.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.chkNull.Name = "chkNull";
            this.chkNull.Size = new System.Drawing.Size(173, 22);
            this.chkNull.TabIndex = 27;
            this.chkNull.Text = "NOT NULL制約を考慮する";
            this.chkNull.UseVisualStyleBackColor = true;
            // 
            // EntityClassCodeGeneratorForm
            // 
            this.AutoScaleDimensions = new System.Drawing.SizeF(7F, 18F);
            this.AutoScaleMode = System.Windows.Forms.AutoScaleMode.Font;
            this.ClientSize = new System.Drawing.Size(831, 661);
            this.Controls.Add(this.chkNull);
            this.Controls.Add(this.label8);
            this.Controls.Add(this.grpObject);
            this.Controls.Add(this.grpDB);
            this.Controls.Add(this.label9);
            this.Controls.Add(this.txtSQL);
            this.Controls.Add(this.chkReturnLine);
            this.Controls.Add(this.txtClassName);
            this.Controls.Add(this.label5);
            this.Controls.Add(this.label7);
            this.Controls.Add(this.grpSource);
            this.Controls.Add(this.grpLng);
            this.Controls.Add(this.chkIniString);
            this.Controls.Add(this.label6);
            this.Controls.Add(this.txtEntityClassCode);
            this.Controls.Add(this.label3);
            this.Controls.Add(this.btnCopy);
            this.Controls.Add(this.btnCreate);
            this.Controls.Add(this.chkComment);
            this.Controls.Add(this.chkPrivateSet);
            this.Controls.Add(this.chkPublic);
            this.Font = new System.Drawing.Font("メイリオ", 9F, System.Drawing.FontStyle.Regular, System.Drawing.GraphicsUnit.Point, ((byte)(128)));
            this.Margin = new System.Windows.Forms.Padding(3, 4, 3, 4);
            this.Name = "EntityClassCodeGeneratorForm";
            this.Text = "エンティティクラスコード生成";
            this.grpObjectType.ResumeLayout(false);
            this.grpObjectType.PerformLayout();
            this.grpLng.ResumeLayout(false);
            this.grpLng.PerformLayout();
            this.grpSource.ResumeLayout(false);
            this.grpSource.PerformLayout();
            this.grpDB.ResumeLayout(false);
            this.grpDB.PerformLayout();
            this.grpObject.ResumeLayout(false);
            this.grpObject.PerformLayout();
            this.ResumeLayout(false);
            this.PerformLayout();

        }

        #endregion

        private System.Windows.Forms.ComboBox cboSchema;
        private System.Windows.Forms.ComboBox cboEntity;
        private System.Windows.Forms.RadioButton rdoTable;
        private System.Windows.Forms.RadioButton rdoView;
        private System.Windows.Forms.RadioButton rdoBoth;
        private System.Windows.Forms.TextBox txtClassName;
        private System.Windows.Forms.CheckBox chkPublic;
        private System.Windows.Forms.CheckBox chkPrivateSet;
        private System.Windows.Forms.CheckBox chkComment;
        private System.Windows.Forms.Button btnCopy;
        private System.Windows.Forms.Label label1;
        private System.Windows.Forms.Label label2;
        private System.Windows.Forms.Label label3;
        private System.Windows.Forms.Label label4;
        private System.Windows.Forms.Label label5;
        private System.Windows.Forms.TextBox txtEntityClassCode;
        private System.Windows.Forms.Button btnCreate;
        private System.Windows.Forms.Label label6;
        private System.Windows.Forms.GroupBox grpObjectType;
        private System.Windows.Forms.RadioButton rdoVB;
        private System.Windows.Forms.RadioButton rdoCSharp;
        private System.Windows.Forms.CheckBox chkIniString;
        private System.Windows.Forms.GroupBox grpLng;
        private System.Windows.Forms.GroupBox grpSource;
        private System.Windows.Forms.RadioButton rdoSQL;
        private System.Windows.Forms.RadioButton rdoObject;
        private System.Windows.Forms.Label label7;
        private System.Windows.Forms.TextBox txtSQL;
        private System.Windows.Forms.CheckBox chkReturnLine;
        private System.Windows.Forms.GroupBox grpDB;
        private System.Windows.Forms.RadioButton rdoOracle;
        private System.Windows.Forms.RadioButton rdoSQLServer;
        private System.Windows.Forms.Label label9;
        private System.Windows.Forms.GroupBox grpObject;
        private System.Windows.Forms.Label label8;
        private System.Windows.Forms.CheckBox chkNull;
    }
}
