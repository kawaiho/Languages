Imports System.Reflection

Public Class ReflectionTest

    'フォルダ
    Private OUTPUT_ROOTPATH As String = "C:\Temp"

    Private txtDir As String = String.Empty
    Private membersDir As String = String.Empty
    Private methodsDir As String = String.Empty
    Private csvDir As String = String.Empty

    'アプリケーション名
    Private _AppName As String = String.Empty

    'ファイル名を指定してアセンブリを読み込む
    Private _Assembly As [Assembly]

    '出力する対象オブジェクトの名前空間
    Private _NameSpaces As New List(Of String)

#Region "イベント"

    'フォームロード
    Private Sub frmMain_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        Me.lblOutDir.Text = OUTPUT_ROOTPATH

    End Sub

    '開くボタンクリック
    Private Sub btnOpen_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnAssSelect.Click

        FileSelect()

        Me.lblAssembly.Text = System.IO.Path.GetFileName(_AppName)

        If _AppName.Equals("") Then
            Exit Sub
        End If

        _Assembly = [Assembly].LoadFrom(_AppName)

        'アセンブリで定義されている型をすべて取得する
        Dim ts As Type() = _Assembly.GetTypes()

        '型の情報を表示する
        Dim t As Type

        Dim allName As New List(Of String)
        Dim partName As New List(Of String)

        For Each t In ts
            allName.Add(t.Namespace)
        Next

        Dim c As New KLib.Util.String.Repetition
        partName = c.Remove(allName)

        Me.lstAll.Items.Clear()

        For Each s As String In partName
            If s IsNot Nothing Then
                Me.lstAll.Items.Add(s)
            End If
        Next

    End Sub

    'リストボックスをダブルクリック
    Private Sub lstAll_MouseDoubleClick(ByVal sender As System.Object, ByVal e As System.Windows.Forms.MouseEventArgs) Handles lstAll.MouseDoubleClick

        If Not (Me.lstSelect.Items.IndexOf(Me.lstAll.SelectedItem) >= 0) Then
            Me.lstSelect.Items.Add(Me.lstAll.SelectedItem.ToString())
            _NameSpaces.Add(Me.lstAll.SelectedItem.ToString())
            Me.btnRun.Enabled = True
        End If

        If _NameSpaces.Count > 0 Then
            Me.btnRun.Enabled = True
        Else
            Me.btnRun.Enabled = False
        End If

    End Sub

    '選択されたリストボックスをダブルクリック
    Private Sub lstSelect_MouseDoubleClick(ByVal sender As System.Object, ByVal e As System.Windows.Forms.MouseEventArgs) Handles lstSelect.MouseDoubleClick

        Dim selObj As Object = Me.lstSelect.SelectedItem

        Me.lstSelect.Items.Remove(selObj)
        _NameSpaces.Remove(selObj.ToString())

        If _NameSpaces.Count > 0 Then
            Me.btnRun.Enabled = True
        Else
            Me.btnRun.Enabled = False
        End If

    End Sub

    '出力ボタンクリック
    Private Sub btnRun_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnRun.Click

        '各種情報の取得
        Dim ref As New KLib.Meta.Reflection
        'ref.RootPath = OUTPUT_ROOTPATH & "\" & System.IO.Path.GetFileNameWithoutExtension(_AppName)
        ref.RootPath = OUTPUT_ROOTPATH & "\" & _Assembly.GetName.Name
        ref.Assembly = _Assembly
        ref.NameSpaces = _NameSpaces


        ref.MainRun()

        'ref.ShowAssembly()
        'ref.OutputCsv()

        MessageBox.Show("終了しました。")

    End Sub

    Private Sub btnOutputDir_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles btnOutDirSelect.Click

        'FolderBrowserDialogクラスのインスタンスを作成
        Dim fbd As New FolderBrowserDialog

        '上部に表示する説明テキストを指定する
        fbd.Description = "フォルダを指定してください。"
        'ルートフォルダを指定する
        'デフォルトでDesktop
        fbd.RootFolder = Environment.SpecialFolder.Desktop
        '最初に選択するフォルダを指定する
        'RootFolder以下にあるフォルダである必要がある
        fbd.SelectedPath = "C:\Windows"
        'ユーザーが新しいフォルダを作成できるようにする
        'デフォルトでTrue
        fbd.ShowNewFolderButton = True

        'ダイアログを表示する
        If fbd.ShowDialog(Me) = Windows.Forms.DialogResult.OK Then
            '選択されたフォルダを表示する
            Me.lblOutDir.Text = fbd.SelectedPath
        End If

    End Sub

#End Region

    Private Sub FileSelect()

        'OpenFileDialogクラスのインスタンスを作成
        Dim ofd As New OpenFileDialog()

        'はじめのファイル名を指定する
        'はじめに「ファイル名」で表示される文字列を指定する
        'ofd.FileName = "default.html"

        'はじめに表示されるフォルダを指定する
        '指定しない（空の文字列）の時は、現在のディレクトリが表示される
        'ofd.InitialDirectory = "C:\"
        ofd.InitialDirectory = "C:\Kawai\MyPG\KawaiSystem\develop\VisualBasic\アプリケーション\CSVファイル参照アプリ\Src\bin\Debug\"

        '[ファイルの種類]に表示される選択肢を指定する
        '指定しないとすべてのファイルが表示される
        'ofd.Filter = "EXEファイル(*.exe)|*.exe"

        '[ファイルの種類]ではじめに
        '「すべてのファイル」が選択されているようにする
        ofd.FilterIndex = 2

        'タイトルを設定する
        ofd.Title = "対象ファイルを選択してください"

        'ダイアログボックスを閉じる前に現在のディレクトリを復元するようにする
        ofd.RestoreDirectory = True

        '存在しないファイルの名前が指定されたとき警告を表示する
        'デフォルトでTrueなので指定する必要はない
        ofd.CheckFileExists = True

        '存在しないパスが指定されたとき警告を表示する
        'デフォルトでTrueなので指定する必要はない
        ofd.CheckPathExists = True

        'ダイアログを表示する
        If ofd.ShowDialog() = Windows.Forms.DialogResult.OK Then
            'OKボタンがクリックされたとき
            '選択されたファイル名を表示する
            _AppName = ofd.FileName
        End If

    End Sub


End Class
