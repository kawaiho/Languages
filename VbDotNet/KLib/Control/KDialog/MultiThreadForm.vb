Imports System
Imports System.Threading
Imports System.ComponentModel

Namespace KDialog

    ''' <summary>
    ''' 呼び出し元とは別スレッドで処理されるクラス
    ''' </summary>
    ''' <remarks>
    ''' キャンセル可能
    ''' </remarks>
    Public Class MultiThreadForm

#Region "変数"

        Enum 使用区分
            制御しない
            制御する
        End Enum

        'プログレスバーの現在値
        Private prg_value As Integer = 0

        '例外エラー
        Private _exErr As Exception = Nothing

        Public ReadOnly Property exErr() As Exception
            Get
                Return _exErr
            End Get
        End Property

        '処理状況
        Private _status As App.EnumClass.ThreadStatus = App.EnumClass.ThreadStatus.NotStart

        Public ReadOnly Property status() As App.EnumClass.ThreadStatus
            Get
                Return _status
            End Get
        End Property

        '--------------------------------------------------------------------------
        'デリゲート
        '--------------------------------------------------------------------------
        Delegate Sub CallBackProc()

        'メソッド委託された時使用するデリゲート型の変数
        Private m_proc As CallBackProc = Nothing

        ''' <summary>
        ''' デリゲート型にメソッドをセットする
        ''' </summary>
        Public WriteOnly Property Proc() As CallBackProc
            Set(ByVal value As CallBackProc)
                m_proc = value
            End Set
        End Property

        Private _kb As 使用区分

#End Region

#Region "コンストラクタ"

        Public Sub New(ByVal kb As 使用区分, ByVal maxValue As Integer)
            MyBase.New()

            InitializeComponent()
            _kb = kb

            Me.ProgressBar1.Maximum = maxValue

        End Sub

#End Region

#Region "Public Method"

        Public Sub SetValue(ByVal val As Integer)

            BackgroundWorker2.ReportProgress(val)

        End Sub

#End Region

#Region "Private Method"

        'プログレスバーの値をプラス１して返す
        Private Function GetProgress() As Integer
            If prg_value < Me.ProgressBar1.Maximum Then
                prg_value += 1
            End If

            Return prg_value
        End Function

#End Region

#Region "イベント処理"

        Private Sub Print_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) _
        Handles MyBase.Load
            '処理開始
            _status = App.EnumClass.ThreadStatus.Progressing
            Me.Text = "処理中です"

            If _kb = 使用区分.制御しない Then
                Me.BackgroundWorker1.RunWorkerAsync()
            Else
                Me.BackgroundWorker2.RunWorkerAsync()
            End If

        End Sub

        Private Sub Print_FormClosing(ByVal sender As System.Object, ByVal e As System.Windows.Forms.FormClosingEventArgs) _
        Handles MyBase.FormClosing

            'キャンセルと同様の処理
            If _kb = 使用区分.制御しない Then
                Me.BackgroundWorker1.CancelAsync()
            Else
                Me.BackgroundWorker2.CancelAsync()
            End If

        End Sub

        'キャンセルボタンクリック時
        Private Sub btnCancel_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) _
        Handles btnCancel.Click

            'キャンセルと同様の処理
            If _kb = 使用区分.制御しない Then
                Me.BackgroundWorker1.CancelAsync()
            Else
                Me.BackgroundWorker2.CancelAsync()
                _status = App.EnumClass.ThreadStatus.Cancel
            End If

        End Sub

#End Region

#Region "バックグランドワーカーのイベント処理"

        'メイン処理
        Private Sub BackgroundWorker2_DoWork(ByVal sender As System.Object, ByVal e As System.ComponentModel.DoWorkEventArgs) _
        Handles BackgroundWorker2.DoWork
            ' このメソッドは別スレッドで実行される
            ' ここではコントロールのプロパティの変更はできない

            Dim worker As BackgroundWorker = CType(sender, BackgroundWorker)

            While True

                '----------------------------------------------
                '処理の実装　開始
                '----------------------------------------------
                Try
                    '例外を発生させるテスト
                    'Dim val As Integer = CInt("a")

                    m_proc()

                Catch ex As Exception
                    _exErr = ex
                    _status = App.EnumClass.ThreadStatus.Err
                    Exit Sub
                End Try

                If _status <> App.EnumClass.ThreadStatus.Cancel Then
                    _status = App.EnumClass.ThreadStatus.Complete
                End If

                '----------------------------------------------
                '処理の実装　終了
                '----------------------------------------------
                Exit While

            End While

        End Sub

        'メイン処理
        Private Sub BackgroundWorker1_DoWork(ByVal sender As System.Object, ByVal e As System.ComponentModel.DoWorkEventArgs) _
        Handles BackgroundWorker1.DoWork
            ' このメソッドは別スレッドで実行される
            ' ここではコントロールのプロパティの変更はできない

            Dim worker As BackgroundWorker = CType(sender, BackgroundWorker)

            While True

                '----------------------------------------------
                '処理の実装　開始
                '----------------------------------------------
                Try
                    '例外を発生させるテスト
                    'Dim val As Integer = CInt("a")

                    Dim i As Integer

                    For i = 1 To Me.ProgressBar1.Maximum
                        ' キャンセルされてないか定期的にチェック
                        If worker.CancellationPending Then
                            e.Cancel = True
                            Return
                        End If

                        m_proc()

                        'プログレスバーの値の更新
                        BackgroundWorker1.ReportProgress(GetProgress())
                    Next


                Catch ex As Exception
                    _exErr = ex
                    _status = App.EnumClass.ThreadStatus.Err
                    Exit Sub
                End Try

                '----------------------------------------------
                '処理の実装　終了
                '----------------------------------------------

                Exit While

            End While

            _status = App.EnumClass.ThreadStatus.Complete

        End Sub

        ' 進ちょく状況の表示
        Private Sub BackgroundWorker1_ProgressChanged(ByVal sender As System.Object, ByVal e As System.ComponentModel.ProgressChangedEventArgs) _
        Handles BackgroundWorker1.ProgressChanged, BackgroundWorker2.ProgressChanged
            Me.ProgressBar1.Value = e.ProgressPercentage
        End Sub

        '処理完了時の処理
        Private Sub BackgroundWorker1_RunWorkerCompleted(ByVal sender As System.Object, ByVal e As System.ComponentModel.RunWorkerCompletedEventArgs) _
        Handles BackgroundWorker1.RunWorkerCompleted, BackgroundWorker2.RunWorkerCompleted

            Try
                '例外エラー発生時、e.Errorに例外オブジェクトがセットされるはずがセットされない為（バグ？）、以下は不可能
                'If e.Error IsNot Nothing Then
                '    MessageBox.Show("Exception有り")
                'End If

                If Not _exErr Is Nothing Then
                    System.Media.SystemSounds.Question.Play()
                    MessageBox.Show("例外エラーが発生した為、処理を終了します。")

                Else
                    If _kb = 使用区分.制御しない Then
                        If e.Cancelled Then
                            _status = App.EnumClass.ThreadStatus.Cancel
                            ' この場合にはe.Resultにはアクセスできない
                        Else
                            ' 処理結果の表示
                            System.Media.SystemSounds.Asterisk.Play()
                            MessageBox.Show("処理が終了しました。")
                        End If
                    Else
                        If _status = App.EnumClass.ThreadStatus.Cancel Then

                        Else
                            ' 処理結果の表示
                            System.Media.SystemSounds.Asterisk.Play()
                            MessageBox.Show("処理が終了しました。")
                        End If

                    End If

                End If

                Me.Close()

            Catch ex As Exception
                Console.WriteLine(ex.Message)
            End Try

        End Sub

#End Region

    End Class

End Namespace
