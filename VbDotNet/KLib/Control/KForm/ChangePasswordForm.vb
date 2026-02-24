Namespace KForm

    Public Class ChangePasswordForm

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

        'シリアライズするアカウントのファイル名
        Private _fileName As String = String.Empty
        Public WriteOnly Property FileName() As String
            Set(ByVal value As String)
                _fileName = value
            End Set
        End Property

        '▼参照用項目
        '処理結果
        Private _changePasswordResult As Result = Result.Cancel
        Public ReadOnly Property ChangePasswordResult() As Result
            Get
                Return _changePasswordResult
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

        Public Sub New(ByVal con As String, ByVal sql1 As String, ByVal sql2 As String)

            ' この呼び出しは、Windows フォーム デザイナで必要です。
            InitializeComponent()

            ' InitializeComponent() 呼び出しの後で初期化を追加します。

            _strDBConnection = con
            _loginSql = sql1
            _pwChangeSql = sql2

        End Sub
#End Region

        Private Sub ChangePassword_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

            Me.txtNowPW.PasswordChar = "*"c
            Me.txtNewPW.PasswordChar = "*"c
            Me.txtNewPW2.PasswordChar = "*"c

            If Not Me.txtAccount.Text.Equals("") Then
                Me.txtNowPW.Select()
            End If

        End Sub

        Private Sub btnChange_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles OKButton.Click
            Change()
        End Sub

        Private Sub Change()

            '必須入力チェック
            If Me.txtAccount.Text.Equals("") Then
                MessageBox.Show("利用者アカウントが空です。入力する必要があります。", "ログイン", MessageBoxButtons.OK, MessageBoxIcon.Information)
                Me.txtAccount.Select()
                Exit Sub
            End If

            '確認入力のチェック
            If Not Me.txtNewPW.Text.Equals(Me.txtNewPW2.Text) Then
                MessageBox.Show("新しいパスワードが新しいパスワードの確認と一致しません。" & vbNewLine & "入力し直してください。", "ログイン", MessageBoxButtons.OK, MessageBoxIcon.Information)
                Me.txtNewPW.Text = ""
                Me.txtNewPW2.Text = ""
                Me.txtNewPW.Select()
                Exit Sub
            End If

            'データベースに問い合わせて確認
            Dim dt As DataTable = Nothing
            Dim sql As String = String.Empty
            Dim db As New DB.SQLSeverUtil(_strDBConnection)

            Try
                sql = String.Format(_loginSql, Me.txtAccount.Text, Me.txtNowPW.Text)

                dt = db.GetDataTable(sql)

                'データ不正
                If (dt.Rows.Count > 1) Then
                    Dim ex As New ChangePasswordDataNgException("データに不整合があります。管理者に問い合わせて下さい。")
                    ex.Data.Add("SQL", sql)
                    Throw ex
                End If

                '該当無し
                If (dt.Rows.Count = 0) Then
                    MessageBox.Show("利用者アカウントまたは古いパスワードが正しくありません。", "ログイン", MessageBoxButtons.OK, MessageBoxIcon.Information)
                    Me.txtAccount.Select()
                    Exit Sub
                End If

                '新しいパスワードの保存
                sql = String.Format(_pwChangeSql, Me.txtNewPW.Text, Me.txtAccount.Text)

                db.Update(sql)

                'OKの場合
                'アカウントの保存
                If Not _fileName.Equals("") Then 'アカウントが保存してあるファイル名があれば

                    Dim c As New FileUtil.Serialize
                    c.SerializeString(Me.txtAccount.Text, _fileName)

                End If

                _changePasswordResult = Result.Ok
                _userDataTable = dt

                Me.Close()

            Catch ex As ChangePasswordDataNgException
                Throw New ChangePasswordDataNgException(, ex)

            Catch ex As Exception
                Throw New Exception(String.Empty, ex)

            Finally
                If dt IsNot Nothing Then
                    dt.Dispose()
                End If

                Me.Cursor = Cursors.Default

            End Try

        End Sub

        Private Sub CancelButton_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
        Handles CancelButton2.Click
            Cancel()
        End Sub

        Private Sub Cancel()
            Me._changePasswordResult = Result.Cancel
            Me.Close()
        End Sub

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
                        Case Else
                            Change()

                    End Select

            End Select

        End Sub

#End Region

#Region "イベント　テキストボックスのキープレス"

        Private Sub TextBox_KeyPress(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyPressEventArgs) _
        Handles txtAccount.KeyPress, txtNowPW.KeyPress, txtNewPW.KeyPress, txtNewPW2.KeyPress

            'EnterやEscapeキーでビープ音が鳴らないようにする
            If e.KeyChar = Microsoft.VisualBasic.ChrW(Keys.Enter) OrElse _
                e.KeyChar = Microsoft.VisualBasic.ChrW(Keys.Escape) Then
                e.Handled = True
            End If

        End Sub

#End Region

    End Class

    Public Class ChangePasswordDataNgException
        Inherits ApplicationException

        Public Sub New(Optional ByVal message As String = "", Optional ByVal innerException As Exception = Nothing)
            MyBase.New(message, innerException)
        End Sub

    End Class

End Namespace
