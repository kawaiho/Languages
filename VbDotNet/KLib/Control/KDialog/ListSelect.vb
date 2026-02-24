Imports System.Windows.Forms

Namespace KDialog

    ''' <summary>
    ''' パスワード確認ダイアログ
    ''' </summary>
    ''' <remarks>
    ''' フォームのプロパティのAcceptButton,CancelButtonは使用していない
    ''' </remarks>
    Public Class ListSelect

        Private _SelectedRowNo As Integer
        ReadOnly Property SelectedRowNo() As Integer
            Get
                Return _SelectedRowNo
            End Get
        End Property

#Region "コンストラクタ"

        Public Sub New(ByVal dt As DataTable)
            MyBase.New()

            InitializeComponent()

            SetDataGridView(Me.DataGridView1)
            Me.DataGridView1.DataSource = dt

        End Sub

#End Region

#Region "イベント　OKボタンクリック処理"

        Private Sub OK_Button_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
        Handles OK_Button.Click

            Try
                RunOK()

            Catch ex As Exception
                MessageBox.Show(ex.Message)
            End Try

        End Sub

#End Region

#Region "イベント　キャンセルボタンクリック処理"

        Private Sub Cancel_Button_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
        Handles Cancel_Button.Click

            Try
                RunCancel()

            Catch ex As Exception
                MessageBox.Show(ex.Message)
            End Try

        End Sub

#End Region

#Region "イベント　キーダウン"

        Private Sub dlgPassword_KeyDown(ByVal sender As System.Object, ByVal e As System.Windows.Forms.KeyEventArgs) Handles MyBase.KeyDown

            Select Case e.KeyCode
                Case Keys.Escape
                    RunCancel()

                Case Keys.Enter
                    Select Case Me.ActiveControl.Name
                        Case Me.Cancel_Button.Name
                            RunCancel()

                        Case Me.OK_Button.Name
                        Case Else
                            RunOK()

                    End Select

            End Select

        End Sub

#End Region

#Region "キャンセル"

        Private Sub RunCancel()

            Me.DialogResult = System.Windows.Forms.DialogResult.Cancel
            Me.Close()

        End Sub

        Private Sub RunOK()

            _SelectedRowNo = Me.DataGridView1.CurrentRow.Index
            Me.DialogResult = System.Windows.Forms.DialogResult.OK
            Me.Close()

        End Sub

        Private Sub SetDataGridView(ByVal dgv As DataGridView)

            With dgv
                '-----------------------------------------
                '　全体の設定
                '-----------------------------------------
                .ColumnHeadersHeight = 25
                .ColumnHeadersHeightSizeMode = DataGridViewColumnHeadersHeightSizeMode.EnableResizing
                .RowHeadersVisible = False
                .BackgroundColor = System.Drawing.SystemColors.Control
                .BorderStyle = BorderStyle.Fixed3D

                '編集不可
                .AllowUserToAddRows = False
                .AllowUserToDeleteRows = False
                .ReadOnly = True

                '複数行選択不許可
                .MultiSelect = False

                'Tabで次のコントロールへ
                .StandardTab = True

                .Font = New System.Drawing.Font("ＭＳ Ｐゴシック", 9.0!, System.Drawing.FontStyle.Regular)
                .ColumnHeadersDefaultCellStyle.Font = New Font("ＭＳ Ｐゴシック", 9, FontStyle.Regular)

                '１行おきに色を変える
                .AlternatingRowsDefaultCellStyle.BackColor = System.Drawing.SystemColors.InactiveCaptionText

                '行選択
                .SelectionMode = DataGridViewSelectionMode.FullRowSelect

                'ヘッダーの色
                '⇒なぜか変化なし
                .ColumnHeadersDefaultCellStyle.BackColor = Color.MediumBlue
                .ColumnHeadersDefaultCellStyle.ForeColor = Color.White

                '選択行の表示スタイル(多分選択行でない)
                .RowsDefaultCellStyle.SelectionBackColor = Color.RoyalBlue
                .RowsDefaultCellStyle.SelectionForeColor = Color.White

            End With

        End Sub

#End Region

    End Class

End Namespace
