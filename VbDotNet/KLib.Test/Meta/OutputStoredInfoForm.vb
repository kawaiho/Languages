Imports System.Configuration
Imports System.Text

Public Class OutputStoredInfoForm

#Region "変数"

    '出力パス
    Private _OutputPath As String = "C:\Kawai\Temp\sp"

    '出力方法
    Private _OutputWay As 出力方法 = 出力方法.ファイル

    'データアクセスクラス
    Private _DB As KLib.DB.SQLSeverUtil

    '出力ファイルの拡張子
    Private _FileExtension As String = "txt"

#End Region

#Region "列挙型"

    Enum 出力方法
        ファイル
        コンソール
    End Enum

#End Region

    'コンストラクタ
    Public Sub New()

        ' この呼び出しは、Windows フォーム デザイナで必要です。
        InitializeComponent()

        ' InitializeComponent() 呼び出しの後で初期化を追加します。

        _OutputPath = "C:\Kawai\Temp\sp"
        _FileExtension = "sql"

        _DB = New KLib.DB.SQLSeverUtil(TestStart.DBConnection)

    End Sub

#Region "イベント"

    'フォームロード
    Private Sub Form1_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        Me.lblOutDir.Text = _OutputPath

    End Sub

    '選択ボタンクリック
    Private Sub btnOutputDir_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnOutDirSelect.Click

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

    '出力ボタンクリック
    Private Sub btnRun_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnRun.Click

        Try
            '出力先のディレクトリ・サブディレクトリを削除
            Dim dir As New KLib.FileUtil.Directory
            dir.Delete(_OutputPath, True)

            'フォルダの作成
            dir.Create(_OutputPath)

            'データ取得
            Dim db As New KLib.Meta.DAデータベース情報(_DB)
            Dim dt As DataTable = db.GetStoredInfo()

            'データ加工
            Dim tempData As New KLib.FileUtil.DefFileOutputSimple
            Dim listInfo As New List(Of KLib.FileUtil.DefFileOutputSimple)

            Dim listObj As New List(Of String)
            Dim text As New StringBuilder
            Dim name As String = String.Empty
            Dim lastIndex As Integer = dt.Rows.Count - 1

            For i As Integer = 0 To dt.Rows.Count - 1

                'textが4000バイト超えた場合、次の行に格納されている為、以下のようにしている
                tempData.FileName = dt.Rows(i).Item("name").ToString
                text.Append(dt.Rows(i).Item("text").ToString)

                '同じオブジェクト名の最後の場合
                If i = lastIndex OrElse _
                 Not tempData.FileName.Equals(dt.Rows(i + 1).Item("name").ToString) Then

                    tempData.Content = text.ToString
                    listInfo.Add(tempData)

                    tempData = New KLib.FileUtil.DefFileOutputSimple
                    text.Length = 0

                End If

            Next

            'データ出力
            If _OutputWay = 出力方法.コンソール Then

                For Each def As KLib.FileUtil.DefFileOutputSimple In listInfo
                    Console.WriteLine("--------------------------------------------------")
                    Console.WriteLine(def.FileName)
                    Console.WriteLine(def.Content)
                    Console.WriteLine("--------------------------------------------------")
                Next

            ElseIf _OutputWay = 出力方法.ファイル Then
                Dim fileIO As New KLib.FileUtil.FileIO
                fileIO.OutputToFile(listInfo, _OutputPath, _FileExtension)
            End If

            'Dim c As New SQLServerStoredInfo(_DbConnection, _OutputPath, _OutputWay)
            'c.MainRun()

            MessageBox.Show("終了しました。")

        Catch ex As Exception
            MessageBox.Show(ex.Message)
        End Try

    End Sub

    Private Sub btnClose_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles btnClose.Click
        Me.Close()
    End Sub

#End Region

End Class