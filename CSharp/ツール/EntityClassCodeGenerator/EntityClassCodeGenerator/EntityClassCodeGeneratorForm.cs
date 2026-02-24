using System;
using System.Collections.Generic;
using System.Data;
using System.Text;
using System.Windows.Forms;

namespace EntityClassCodeGenerator
{
    /// <summary>
    /// エンティティクラスコード生成フォーム
    /// </summary>
    public partial class EntityClassCodeGeneratorForm : Form
    {
        enum TargetLng
        {
            VB = 1,
            CSharp = 2,
        }

        /// <summary>
        /// コンストラクタ。
        /// </summary>
        public EntityClassCodeGeneratorForm()
        {
            InitializeComponent();
            rdoObject.Checked = true;

            // コントロールの初期設定
            InitializeControl(true);

            // イベントの割り当て
            rdoSQLServer.CheckedChanged += RdoDB_Changed;
            rdoObject.CheckedChanged += RdoSource_Changed;
            cboSchema.SelectedIndexChanged += CboSchema_SelectedIndexChanged;
            rdoTable.CheckedChanged += RdoTableAndView_Changed;
            btnCreate.Click += BtnCreate_Click;
            btnCopy.Click += BtnCopy_Click;

            // フィールドの初期化
            _accessor = new DatabaseAccessorOracle();

            // イベント実行
            RdoDB_Changed(null, null);
        }

        /// <summary>
        /// データベースアクセスクラス。
        /// </summary>
        private IDataAccessor _accessor;

        #region 処理メソッド

        /// <summary>
        /// コントロールの設定
        /// </summary>
        private void InitializeControl(Boolean isFirst)
        {
            // コントロールの初期設定
            if (isFirst)
            {
                rdoVB.Checked = true;
                rdoSQLServer.Checked = true;
                cboSchema.DropDownStyle = ComboBoxStyle.DropDownList;
                rdoTable.Checked = true;
                cboEntity.DropDownStyle = ComboBoxStyle.DropDownList;
                chkPublic.Checked = true;
                chkComment.Checked = true;
                chkIniString.Checked = true;
                chkReturnLine.Checked = true;
            }

            if (rdoObject.Checked)
            {
                txtSQL.Enabled = false;
                cboSchema.Enabled = true;
                grpObjectType.Enabled = true;
                cboEntity.Enabled = true;
                txtClassName.Enabled = false;
            }
            else
            {
                txtSQL.Enabled = true;
                cboSchema.Enabled = false;
                grpObjectType.Enabled = false;
                cboEntity.Enabled = false;
                txtClassName.Enabled = true;
            }
        }

        /// <summary>
        /// スキーマリストを設定する。
        /// </summary>
        private void SetSchemaList()
        {
            // スキーマの一覧をコンボボックスに設定する
            List<string> schemas = _accessor.GetSchemas();
            cboSchema.DataSource = schemas;
        }

        /// <summary>
        /// テーブルリストを設定する。
        /// </summary>
        private void SetTableList()
        {
            cboEntity.DataSource = null;
            //cboEntity.Items.Add("dummy");
            //cboEntity.Items.Clear();

            var schema = cboSchema.Text;
            List<string> entities = new List<string>();
            if (rdoTable.Checked || rdoBoth.Checked)
            {
                // テーブルの一覧を取得
                entities.AddRange(_accessor.GetTables(schema));
            }
            if (rdoView.Checked || rdoBoth.Checked)
            {
                // ビューの一覧を取得
                entities.AddRange(_accessor.GetViews(schema));
            }

            // テーブル／ビューの一覧をコンボボックスに設定する
            cboEntity.DataSource = entities;
        }

        /// <summary>
        /// データベースのオブジェクトをもとにエンティティクラスを作成する。
        /// </summary>
        private void CreateEntityClassFromDatabaseObject()
        {
            var language = rdoVB.Checked ? TargetLng.VB : TargetLng.CSharp;
            var schema = cboSchema.Text;
            var tableName = cboEntity.Text;
            var isPublic = chkPublic.Checked;
            var hasComment = chkComment.Checked;
            var isPrivateSet = chkPrivateSet.Checked;
            var iniString = chkIniString.Checked;
            var className = txtClassName.Text;
            var indSpace = "    ";
            var isAppendNull = chkNull.Checked;

            // データベースに接続して対象テーブル／ビューの列定義情報を取得する
            DataTable dataSource = null;
            DataTable comments = null;
            if (rdoObject.Checked)
            {
                dataSource = _accessor.GetTableSchema(schema, tableName);
                comments = _accessor.GetComments(schema, tableName);
                className = NamingRulesConveter.ToPascalTableName(tableName);
            }
            else
            {
                dataSource = _accessor.GetTableSchema(txtSQL.Text);
                className = txtClassName.Text;
            }

            var context = "";

            StringBuilder sb = new StringBuilder();

            if (language == TargetLng.CSharp)
            {
                if (hasComment)
                {
                    sb.AppendLine("/// <summary>").Append("/// ");
                    if (comments != null && comments.Rows.Count > 0)
                    {
                        sb.Append(comments.Rows[0]["TABLE_JNAME"].ToString());
                    }
                    sb.AppendLine("");
                    sb.AppendLine("/// </summary>");
                }

                if (isPublic)
                {
                    sb.Append("public");
                }
                else
                {
                    sb.Append("protected internal");
                }
                sb.AppendLine($" class {className}");
                sb.AppendLine("{");

                int i = 0;
                foreach (DataColumn column in dataSource.Columns)
                {
                    if (hasComment)
                    {
                        sb.AppendLine($"{indSpace}/// <summary>");
                        sb.Append($"{indSpace}/// ");
                        if (comments != null && comments.Rows.Count > 0)
                        {
                            sb.Append(comments.Rows[i]["COLUMN_JNAME"].ToString());
                        }
                        sb.AppendLine("");
                        sb.AppendLine($"{indSpace}/// </summary>");
                    }

                    sb.Append($"{indSpace}public ");
                    sb.Append(DataTypeConveter.ConvertTypeNameForCSharp(column.DataType.Name, column.AllowDBNull, isAppendNull));
                    sb.Append(" ");
                    sb.Append(NamingRulesConveter.ToPascal(column.ColumnName));
                    sb.Append(" { get;");
                    if (isPrivateSet)
                    {
                        sb.Append(" private");
                    }
                    sb.Append(" set; }");

                    if (column.DataType.Name.Equals("String") && iniString)
                    {
                        sb.Append(" = string.Empty;");
                    }
                    sb.AppendLine("");

                    if (chkReturnLine.Checked)
                    {
                        sb.AppendLine("");
                    }

                    i += 1;
                }

                sb.Append("}");
            }
            else
            {
                if (hasComment)
                {
                    sb.AppendLine("''' <summary>");
                    sb.Append("''' ");
                    if (comments != null && comments.Rows.Count > 0)
                    {
                        sb.Append(comments.Rows[0]["TABLE_JNAME"].ToString());
                    }
                    sb.AppendLine("");
                    sb.AppendLine("''' </summary>");
                }

                if (isPublic)
                {
                    sb.Append("Public");
                }
                else
                {
                    sb.Append("Protected internal");
                }
                sb.AppendLine($" Class {className}");

                int i = 0;
                foreach (DataColumn column in dataSource.Columns)
                {
                    if (hasComment)
                    {
                        sb.AppendLine($"{indSpace}''' <summary>");
                        sb.Append($"{indSpace}''' ");
                        if (comments != null && comments.Rows.Count > 0)
                        {
                            sb.Append(comments.Rows[i]["COLUMN_JNAME"].ToString());
                        }
                        sb.AppendLine("");
                        sb.AppendLine($"{indSpace}''' </summary>");
                    }

                    sb.Append($"{indSpace}Public Property ");
                    sb.Append(NamingRulesConveter.ToPascal(column.ColumnName));
                    sb.Append(" As ");
                    sb.Append(DataTypeConveter.ConvertTypeNameForVB(column.DataType.Name, column.AllowDBNull, isAppendNull));

                    if (column.DataType.Name.Equals("String") && iniString)
                    {
                        sb.Append(" = String.Empty");
                    }

                    sb.AppendLine("");

                    if (chkReturnLine.Checked)
                    {
                        sb.AppendLine("");
                    }

                    i += 1;
                }

                sb.Append("End Class");
            }

            context = sb.ToString();

            // テキストボックスにエンティティクラスのコードを設定する
            txtEntityClassCode.Text = context;

            // クリップボードにコピーする
            CopyClassCodeText();
        }

        /// <summary>
        /// エンティティクラスコードをクリップボードにコピーする。
        /// </summary>
        private void CopyClassCodeText()
        {
            if (!string.IsNullOrWhiteSpace(txtEntityClassCode.Text))
            {
                // クリップボードにコピー
                Clipboard.SetText(txtEntityClassCode.Text.TrimEnd());
            }
        }

        #endregion

        #region イベントハンドラーメソッド

        /// <summary>
        /// DB変更時のイベント。
        /// </summary>
        /// <param name="sender">イベントを発生させたオブジェクトへの参照</param>
        /// <param name="e">イベント引数</param>
        private void RdoDB_Changed(object sender, EventArgs e)
        {
            try
            {
                this.Cursor = Cursors.WaitCursor;

                if (rdoSQLServer.Checked)
                {
                    _accessor = new DatabaseAccessorSQLServer();
                }
                else
                {
                    _accessor = new DatabaseAccessorOracle();
                }
                SetSchemaList();
                SetTableList();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
                this.Cursor = Cursors.Default;
            }
        }

        /// <summary>
        /// 作成元変更時のイベント。
        /// </summary>
        /// <param name="sender">イベントを発生させたオブジェクトへの参照</param>
        /// <param name="e">イベント引数</param>
        private void RdoSource_Changed(object sender, EventArgs e)
        {
            try
            {
                this.Cursor = Cursors.WaitCursor;
                InitializeControl(false);
                //SetTableList();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
                this.Cursor = Cursors.Default;
            }
        }

        /// <summary>
        /// スキーマコンボボックス選択インデックス変更時のイベント。
        /// </summary>
        /// <param name="sender">イベントを発生させたオブジェクトへの参照</param>
        /// <param name="e">イベント引数</param>
        private void CboSchema_SelectedIndexChanged(object sender, EventArgs e)
        {
            try
            {
                this.Cursor = Cursors.WaitCursor;
                SetTableList();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
                this.Cursor = Cursors.Default;
            }
        }

        /// <summary>
        /// テーブル／ビューチェック値変更時のイベント。
        /// </summary>
        /// <param name="sender">イベントを発生させたオブジェクトへの参照</param>
        /// <param name="e">イベント引数</param>
        private void RdoTableAndView_Changed(object sender, EventArgs e)
        {
            try
            {
                this.Cursor = Cursors.WaitCursor;
                SetTableList();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
                this.Cursor = Cursors.Default;
            }
        }

        /// <summary>
        /// 作成ボタンクリック時のイベント。
        /// </summary>
        /// <param name="sender">イベントを発生させたオブジェクトへの参照</param>
        /// <param name="e">イベント引数</param>
        private void BtnCreate_Click(object sender, EventArgs e)
        {
            try
            {
                this.Cursor = Cursors.WaitCursor;
                CreateEntityClassFromDatabaseObject();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
            finally
            {
                this.Cursor = Cursors.Default;
            }
        }

        /// <summary>
        /// コピーボタンクリック時のイベント。
        /// </summary>
        /// <param name="sender">イベントを発生させたオブジェクトへの参照</param>
        /// <param name="e">イベント引数</param>
        private void BtnCopy_Click(object sender, EventArgs e)
        {
            try
            {
                CopyClassCodeText();
            }
            catch (Exception ex)
            {
                MessageBox.Show(ex.Message);
            }
        }

        #endregion
    }
}
