Imports System.Text
Imports System.Xml.Serialization
Imports System.Data.SqlClient

Namespace KForm

    Public Class LoginForm
        Inherits System.Windows.Forms.Form

#Region "列挙型"

        '処理結果
        Public Enum Result
            Ok
            Cancel
        End Enum

#End Region

#Region "変数・プロパティ"

        '▼必須項目
        'DB接続文字列
        Private _strDBConnection As String = String.Empty

        '認証確認SQL文
        Private _loginSql As String = String.Empty

        '▼任意項目
        'パスワード変更SQL文
        Private _pwChangeSql As String = String.Empty
        Public WriteOnly Property PwChangeSql() As String
            Set(ByVal value As String)
                _pwChangeSql = value
            End Set
        End Property

        'タイトル
        Private _title As String = String.Empty
        Public WriteOnly Property Title() As String
            Set(ByVal value As String)
                _title = value
            End Set
        End Property

        'シリアライズするアカウントのファイル名
        Private _fileName As String = String.Empty
        Public WriteOnly Property FileName() As String
            Set(ByVal value As String)
                _fileName = value
            End Set
        End Property

        '▼参照用項目
        '処理結果
        Private _loginResult As Result = Result.Cancel
        Public ReadOnly Property LoginResult() As Result
            Get
                Return _loginResult
            End Get
        End Property

        'ユーザー情報のデータテーブル
        Private _userDataTable As DataTable
        Public ReadOnly Property UserDataTable() As DataTable
            Get
                Return _userDataTable
            End Get
        End Property

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal con As String, ByVal sql As String)

            ' この呼び出しは、Windows フォーム デザイナで必要です。
            InitializeComponent()

            ' InitializeComponent() 呼び出しの後で初期化を追加します。

            _strDBConnection = con
            _loginSql = sql

        End Sub
#End Region


#Region "イベント　フォームロード処理"
        Private Sub Login_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

            '■引数の任意項目
            'パスワード変更ＳＱＬ
            If _pwChangeSql.Equals("") Then
                Me.LinkLabel1.Visible = False
            End If

            'タイトル
            If Not _title.Equals("") Then
                Me.Text = _title
            End If

            '■パスワードにマスクをかける
            Me.txtPassword.PasswordChar = "*"c

            '■アカウントの取り出し
            If Not _fileName.Equals("") Then 'アカウントが保存してあるファイル名があれば

                Dim st As String = String.Empty
                Dim c As New FileUtil.Serialize

                Try
                    c.DeSerializeString(st, _fileName)

                Catch ex As System.IO.FileNotFoundException
                    'ファイルが見つからなかった場合はセットなし
                Catch ex As System.IO.DirectoryNotFoundException
                    'ディレクトリが見つからなかった場合はセットなし
                Catch ex As Exception
                    'その他の例外処理
                    Dim myEx As New Exception(String.Empty, ex)
                    Throw myEx
                End Try

                If st.Equals("") Then
                    Me.txtAccount.Select()
                Else
                    Me.txtAccount.Text = st
                    Me.txtPassword.Select()
                End If

            Else
                Me.CheckBox1.Visible = False
            End If

        End Sub
#End Region

#Region "OKボタンクリック処理"

        Private Sub OKButton_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles OKButton.Click
            OK()
        End Sub

#End Region

#Region "OK処理"

        Private Sub OK()

            Me.Cursor = Cursors.WaitCursor

            '必須入力チェック
            If Me.txtAccount.Text.Equals("") Then
                MessageBox.Show("利用者アカウントが空です。入力する必要があります。", "ログイン", MessageBoxButtons.OK, MessageBoxIcon.Information)
                Me.txtAccount.Select()
                Exit Sub
            End If

            'データベースに問い合わせて確認
            Dim dt As DataTable = Nothing

            Try
                Dim sql As String = String.Format(_loginSql, Me.txtAccount.Text, Me.txtPassword.Text)
                Dim db As New DB.SQLSeverUtil(_strDBConnection)

                dt = db.GetDataTable(sql)

                'データ不正
                If (dt.Rows.Count > 1) Then
                    Throw New LoginDataNgException("データに不整合があります。管理者に問い合わせて下さい。")
                End If

                '該当無し
                If (dt.Rows.Count = 0) Then
                    MessageBox.Show("ログインできません。" & vbNewLine & "利用者アカウント名とパスワードを確認して、もう一度入力してください。", "ログイン", MessageBoxButtons.OK, MessageBoxIcon.Information)
                    Me.txtAccount.Select()
                    Exit Sub
                End If

                'OKの場合
                'アカウントの保存
                If Not _fileName.Equals("") Then 'アカウントが保存してあるファイル名があれば
                    If Me.CheckBox1.Checked Then

                        Dim c As New FileUtil.Serialize
                        c.SerializeString(Me.txtAccount.Text, _fileName)

                    End If
                End If

                _userDataTable = dt
                _loginResult = Result.Ok

                Me.Close()

            Catch ex As LoginDataNgException
                Throw New LoginDataNgException(, ex)

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)

            Finally
                If dt IsNot Nothing Then
                    dt.Dispose()
                End If

                Me.Cursor = Cursors.Default

            End Try

        End Sub

#End Region

#Region "キャンセルボタンクリック処理"

        Private Sub CancelButton_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles CancelButton2.Click
            Cancel()
        End Sub

#End Region

#Region "キャンセル処理"

        Private Sub Cancel()
            Me._loginResult = Result.Cancel
            Me.Close()
        End Sub

#End Region

#Region "イベント　キーダウン"

        Private Sub Login_KeyDown(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyEventArgs) Handles MyBase.KeyDown

            Select Case e.KeyCode

                Case Keys.Escape
                    Cancel()

                Case Keys.Enter
                    Select Case Me.ActiveControl.Name
                        Case Me.CancelButton2.Name
                            Cancel()

                        Case Me.OKButton.Name
                            OK()
                        Case Else
                            OK()
                    End Select

            End Select

        End Sub

#End Region

#Region "イベント　テキストボックスのキープレス"

        Private Sub TextBox_KeyPress(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyPressEventArgs) Handles txtAccount.KeyPress, txtPassword.KeyPress

            'EnterやEscapeキーでビープ音が鳴らないようにする
            If e.KeyChar = Microsoft.VisualBasic.ChrW(Keys.Enter) OrElse _
                e.KeyChar = Microsoft.VisualBasic.ChrW(Keys.Escape) Then
                e.Handled = True
            End If

        End Sub

#End Region

#Region "イベント　パスワードの変更クリック"

        Private Sub LinkLabel1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles LinkLabel1.Click

            Using f As New KLib.KForm.ChangePasswordForm(_strDBConnection, _loginSql, _pwChangeSql)

                f.FileName = _fileName
                f.txtAccount.Text = Me.txtAccount.Text

                Try
                    Me.Visible = False
                    f.ShowDialog()

                    Select Case f.ChangePasswordResult
                        Case KLib.KForm.ChangePasswordForm.Result.Ok
                            _loginResult = KLib.KForm.LoginForm.Result.Ok
                            _userDataTable = f.UserDataTable
                            Me.Close()

                        Case KLib.KForm.ChangePasswordForm.Result.Cancel
                            Me.Visible = True

                    End Select

                Catch ex As ChangePasswordDataNgException
                    Throw New ChangePasswordDataNgException(, ex)

                Catch ex As Exception
                    Throw New Exception(String.Empty, ex)

                End Try

            End Using

        End Sub

#End Region

    End Class

    Public Class LoginDataNgException
        Inherits ApplicationException

        Public Sub New(Optional ByVal message As String = "", Optional ByVal innerException As Exception = Nothing)
            MyBase.New(message, innerException)
        End Sub

    End Class

End Namespace
