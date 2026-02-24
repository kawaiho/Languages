Public Class DisplayUtilTest

    '複数メソッドで共有して使用する場合
    Private _db As KLib.DB.SQLSeverUtil

    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。
        _db = New KLib.DB.SQLSeverUtil(TestStart.DBConnection)

        KLib.Util.ControlUtil.ClearForLabel(Me)

        Me.DataGridView1.DataSource = KLib.DebugUtil.MakeData.DataTable_varType

    End Sub

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            Dim dt As DataTable = GetData()

            Util.DisplayUtil.ItemValue(Me.Label1, dt.Rows(0).Item("SEQ_TICKET_CARD_NO"))
            Util.DisplayUtil.ItemValue(Me.Label2, dt.Rows(0).Item("会社コード"))
            Util.DisplayUtil.ItemValue(Me.Label3, dt.Rows(0).Item("営業所コード"))
            Util.DisplayUtil.ItemValue(Me.Label4, dt.Rows(0).Item("決済料金"))
            Util.DisplayUtil.ItemValue(Me.Label5, dt.Rows(0).Item("SEQ_CARD_LINE_NO"))
            Util.DisplayUtil.ItemValue(Me.Label6, dt.Rows(0).Item("利用日付"), Util.DisplayUtil.表記フォーマット.日付, "yyyy/MM/dd")
            Util.DisplayUtil.ItemValue(Me.Label7, dt.Rows(0).Item("乗車地"))
            Util.DisplayUtil.ItemValue(Me.Label8, dt.Rows(0).Item("営業種別"))

        Catch ex As Exception
            'MyLib.LogUtil.Log.Output(New StackFrame(True), ex)
            'MyLib.Forms.MyMessage.ShowExceptionMessaage(ex)
            Exit Sub
        End Try

    End Sub

    Public Function GetData() As DataTable

        Try
            Dim dt As DataTable
            Dim sbSQL As New System.Text.StringBuilder
            sbSQL.Length = 0
            sbSQL.Append("SELECT * FROM チケットカードデータエラー WHERE カード番号='009518001001'")
            'sbSQL.Append("SELECT * FROM チケットカードデータエラー WHERE SEQ_TICKET_CARD_NO='1'")
            dt = _db.GetDataTable(sbSQL.ToString)

            Return dt

        Catch ex As Exception
            Throw ex
        End Try

    End Function

    Private Sub ShowDetail()

        Dim cell As DataGridViewCell = Me.DataGridView1.CurrentCell

        If cell Is Nothing Then
            Exit Sub
        End If

        Dim r As Integer = cell.RowIndex

        'MyLib.Display.ItemValue(Me.TextBox1, Me.DataGridView1.Item("数字", r).Value)
        Util.DisplayUtil.ItemValue(Me.TextBox1, Me.DataGridView1.Item("数字", r).Value, Util.DisplayUtil.表記フォーマット.数値＿桁区切り)
        Util.DisplayUtil.ItemValue(Me.TextBox2, Me.DataGridView1.Item("マイナス数字", r).Value)
        Util.DisplayUtil.ItemValue(Me.TextBox3, Me.DataGridView1.Item("小数", r).Value)
        Util.DisplayUtil.ItemValue(Me.lblDeteil1, Me.DataGridView1.Item("文字型数字", r).Value)
        Util.DisplayUtil.ItemValue(Me.lblDetail2, Me.DataGridView1.Item("文字型", r).Value)
        'MyLib.Display.ItemValue(Me.lblDetail2, Nothing)
        'MyLib.Display.ItemValue(Me.lblDetail3, Me.DataGridView1.Item("日付", r).Value)
        Util.DisplayUtil.ItemValue(Me.lblDetail3, Me.DataGridView1.Item("日付", r).Value, Util.DisplayUtil.表記フォーマット.日付, "yyyy/MM/dd")
        Util.DisplayUtil.ItemValue(Me.TextBox4, Me.DataGridView1.Item("ブール型", r).Value)
        Util.DisplayUtil.ItemValue(Me.lblDetail4, Me.DataGridView1.Item("郵便番号", r).Value, Util.DisplayUtil.表記フォーマット.郵便番号＿ハイフン有)



    End Sub

    Private Sub dgv_CurrentCellChanged(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles DataGridView1.CurrentCellChanged

        Try
            ShowDetail()

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub


End Class