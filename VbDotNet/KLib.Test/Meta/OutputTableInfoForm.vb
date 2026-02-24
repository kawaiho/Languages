Imports System.Configuration
Imports System.Data.SqlClient

Public Class OutputTableInfoForm

#Region "変数"

    '出力パス
    Private _OutputPath As String = "C:\Kawai\Temp\table"

    'データアクセスクラス
    Private _DB As KLib.DB.SQLSeverUtil
    Private _DB_Get As KLib.Meta.DAデータベース情報

    '出力ファイルの拡張子
    Private _FileExtension As String = "txt"

    'テーブル一覧取得コマンド
    Private _GetTableListCommand As String = "sp_tables"

#End Region

    'コンストラクタ
    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。

        _DB = New KLib.DB.SQLSeverUtil(TestStart.DBConnection)
        _DB_Get = New KLib.Meta.DAデータベース情報(_DB)

    End Sub

#Region "イベント"

    'フォームロード
    Private Sub frmOutputInfo_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles MyBase.Load

        '初期表示
        Me.lblOutDir.Text = _OutputPath

        'テーブル一覧取得
        Dim dt As DataTable = _DB.GetDataTableByStored(_GetTableListCommand)
        Me.lblAllCount.Text = dt.Rows.Count.ToString()

        If dt.Rows.Count = 0 Then
            Exit Sub
        End If

        For i As Integer = 0 To dt.Rows.Count - 1
            If Not TypeOf dt.Rows(i).Item("TABLE_NAME") Is DBNull Then
                If dt.Rows(i).Item("TABLE_OWNER").Equals("dbo") Then
                    Me.lstTable.Items.Add(dt.Rows(i).Item("TABLE_NAME").ToString)
                End If
            End If
        Next

    End Sub

    '選択ボタンクリック
    Private Sub btnOutputDir_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles btnOutDirSelect.Click

        'FolderBrowserDialogクラスのインスタンスを作成
        Dim fbd As New FolderBrowserDialog

        '上部に表示する説明テキストを指定する
        fbd.Description = "フォルダを指定してください。"
        'ルートフォルダを指定する
        'デフォルトでDesktop
        fbd.RootFolder = Environment.SpecialFolder.Desktop
        '最初に選択するフォルダを指定する
        If _OutputPath.Equals("") Then
            fbd.SelectedPath = "C:\Windows"
        Else
            fbd.SelectedPath = _OutputPath
        End If
        'ユーザーが新しいフォルダを作成できるようにする
        'デフォルトでTrue
        fbd.ShowNewFolderButton = True

        'ダイアログを表示する
        If fbd.ShowDialog(Me) = Windows.Forms.DialogResult.OK Then
            '選択されたフォルダを表示する
            Me.lblOutDir.Text = fbd.SelectedPath
        End If

    End Sub

    Private Sub btnRun_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles btnRun.Click

        If lstTable.Items.Count.Equals(0) Then
            Exit Sub
        End If

        If Me.lstTable.SelectedItem Is Nothing Then
            MessageBox.Show("選択されていません。")
            Exit Sub
        End If

        '出力先のディレクトリ・サブディレクトリを削除
        Dim dir As New KLib.FileUtil.Directory
        dir.Delete(_OutputPath, True)

        'フォルダの作成
        dir.Create(_OutputPath)

        'データ出力
        If Not OutData() Then
            Exit Sub
        End If

        MessageBox.Show("出力が終了しました。")

    End Sub

    '閉じる
    Private Sub btnClose_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles btnClose.Click
        Me.Close()
    End Sub

    Private Sub lstTable_SelectedValueChanged(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles lstTable.SelectedValueChanged
        Me.lblSelectCount.Text = Me.lstTable.SelectedItems.Count.ToString()
    End Sub

    Private Sub lstKekka_MouseDoubleClick(ByVal sender As System.Object, ByVal e As System.Windows.Forms.MouseEventArgs) _
    Handles lstTable.MouseDoubleClick
        Me.lstTable.Items.Remove(Me.lstTable.SelectedItem.ToString())
    End Sub

#End Region

    'データ出力
    Private Function OutData() As Boolean

        Dim sw As System.IO.StreamWriter = Nothing


        Try
            Dim csv As KLib.FileUtil.CsvToFile
            Dim outputText As String = String.Empty
            Dim outputPath As String = String.Empty
            Dim dt As DataTable

            For Each item As String In Me.lstTable.SelectedItems

                outputPath = Me.lblOutDir.Text & "\" & item & "." & _FileExtension
                outputText = ""
                dt = _DB_Get.GetTableInfo(item)
                csv = New KLib.FileUtil.CsvToFile(dt, outputPath, KLib.KConst.Encode.SHIFT)
                csv.IsHeader = False
                csv.OutputRun()

            Next

            Return True

        Catch ex As Exception
            MessageBox.Show(ex.Message)
            Return False
        Finally
            '閉じる
            If sw IsNot Nothing Then
                sw.Dispose()
            End If
        End Try

    End Function

End Class
