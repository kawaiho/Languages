'Option Strict Off
Imports System.Data.SqlClient

Public Class DataUtilTest2

    '複数メソッドで共有して使用する場合
    Private _db As KLib.DB.SQLSeverUtil

    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。
        _db = New KLib.DB.SQLSeverUtil(TestStart.DBConnection)

        KLib.Util.ControlUtil.ClearForLabel(Me)

    End Sub

    'データテーブルを取得
    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Try
            Dim dt As DataTable = GetData()
            Dim dInt16 As Int16
            Dim dInt32 As Int32
            Dim dInt64 As Int64
            Dim dDouble As Double
            Dim dDecimal As Decimal
            Dim dString As String = Nothing
            Dim dDate As Date = Nothing
            Dim defDate As Date = CDate("1900/01/01")

            Dim data As New Util.DataUtil
            data.ConsoleOuts = True

            If dt.Rows.Count > 0 Then
                Me.Label1.Text = dt.Rows(0).Item("SEQ_TICKET_CARD_NO").ToString
                Me.Label2.Text = dt.Rows(0).Item("会社コード").ToString
                Me.Label3.Text = dt.Rows(0).Item("営業所コード").ToString
                Me.Label4.Text = dt.Rows(0).Item("決済料金").ToString
                Me.Label5.Text = dt.Rows(0).Item("SEQ_CARD_LINE_NO").ToString
                Me.Label6.Text = dt.Rows(0).Item("利用日付").ToString
                Me.Label7.Text = dt.Rows(0).Item("乗車地").ToString
                Me.Label8.Text = dt.Rows(0).Item("営業種別").ToString

                'エラー発生
                'dat = CType(dt.Rows(0).Item("利用日付"), Date)
                'int = CType(dt.Rows(0).Item("営業種別"), Integer)
                'str = CType(dt.Rows(0).Item("SEQ_CARD_NO"), String)
                'int = CType(dt.Rows(0).Item("会社コード"), Integer)

                '指定データ型に代入（nullのエラーを回避）
                Console.WriteLine("1------------------------------")
                data.SetDataValue(dt.Rows(0).Item("営業種別"), dInt16)
                data.SetDataValue(dt.Rows(0).Item("SEQ_TICKET_CARD_NO"), dString)
                data.SetDataValue(dt.Rows(0).Item("SEQ_CARD_NO"), dString)
                data.SetDataValue(dt.Rows(0).Item("会社コード"), dInt16)
                data.SetDataValue(dt.Rows(0).Item("営業所コード"), dInt16)
                data.SetDataValue(dt.Rows(0).Item("決済料金"), dInt64)
                data.SetDataValue(dt.Rows(0).Item("利用日付"), dDate, defDate)
                data.SetDataValue(dt.Rows(0).Item("乗車地"), dString)

                Console.WriteLine("2------------------------------")
                data.SetDataValue(0, dInt16)
                data.SetDataValue(1, dInt32)
                data.SetDataValue(2, dInt64)
                data.SetDataValue(3, dDecimal)
                data.SetDataValue(4, dDouble)
                data.SetDataValue("5", dString)
                data.SetDataValue(Now, dDate, defDate)

                Console.WriteLine("3------------------------------")
                data.SetDataValue(Nothing, dInt16)
                data.SetDataValue(Nothing, dInt32)
                data.SetDataValue(Nothing, dInt64)
                data.SetDataValue(Nothing, dDecimal)
                data.SetDataValue(Nothing, dDouble)
                data.SetDataValue(Nothing, dString)
                data.SetDataValue(Nothing, dDate, defDate)

            End If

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

    Public Function GetData2() As SqlDataReader

        Try
            Dim cn As SqlConnection
            cn = New SqlConnection(TestStart.DBConnection)
            cn.Open()

            Dim myCommand As SqlCommand
            Dim myReader As SqlDataReader

            Dim sbSQL As New System.Text.StringBuilder
            sbSQL.Length = 0
            sbSQL.Append("SELECT")
            sbSQL.Append(" 会社コード")
            sbSQL.Append(",営業所コード")
            sbSQL.Append(",利用日付")
            sbSQL.Append(",入力日付")
            sbSQL.Append(",出庫日付")
            sbSQL.Append(",種別")
            sbSQL.Append(",チケット番号")
            sbSQL.Append(",営業種別")
            sbSQL.Append(",旧顧客コード")
            sbSQL.Append(",新顧客コード")
            sbSQL.Append(",決済料金")
            sbSQL.Append(",迎料")
            sbSQL.Append(",立替")
            sbSQL.Append(",メーター料金")
            sbSQL.Append(",早朝予約")
            sbSQL.Append(",割引区分")
            sbSQL.Append(",割引金額")
            sbSQL.Append(",他社顧客コード")
            sbSQL.Append(",有効期限")
            sbSQL.Append(",伝票番号")
            sbSQL.Append(",日報番号")
            sbSQL.Append(",営業回数")
            sbSQL.Append(",車番")
            sbSQL.Append(",乗務員コード")
            sbSQL.Append(",時間自")
            sbSQL.Append(",時間至")
            sbSQL.Append(",発行機関コード")
            sbSQL.Append(",カード番号")
            sbSQL.Append(",報告")
            sbSQL.Append(",乗車地")
            sbSQL.Append(",降車地")
            sbSQL.Append(",経由地")
            sbSQL.Append(",乗経度")
            sbSQL.Append(",乗緯度")
            sbSQL.Append(",経経度")
            sbSQL.Append(",経緯度")
            sbSQL.Append(",降経度")
            sbSQL.Append(",降緯度")
            sbSQL.Append(" FROM")
            sbSQL.Append(" チケットカードデータエラー")
            sbSQL.Append(" WHERE")
            sbSQL.Append("     カード番号='009518001001'")

            '            sbSQL.Append("SELECT * FROM チケットカードデータエラー WHERE カード番号='009518001001'")

            myCommand = New SqlCommand(sbSQL.ToString, cn)
            myReader = myCommand.ExecuteReader()

            Return myReader

        Catch ex As Exception
            Throw ex
        End Try

    End Function

End Class