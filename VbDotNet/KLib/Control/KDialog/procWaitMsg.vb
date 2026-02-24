Imports System
Imports System.Collections.Generic
Imports System.ComponentModel
Imports System.Data
Imports System.Drawing
Imports System.Text
Imports System.Windows.Forms
Imports System.Threading

Namespace KDialog

    ''' <summary>
    ''' しばらくお待ちくださいダイアログ
    ''' </summary>
    ''' <remarks>
    ''' デリゲートを使用している為、例外処理は特殊なやり方になっている（呼び出し元で実装）。
    ''' キャンセルはできない。
    ''' プロパティのlimitTimeに時間がセットされている場合は、その時間が経過したら強制終了する。
    ''' </remarks>
    Public Class procWaitMsg
        Inherits Form

#Region "変数"

        '経過した時間
        Private progressTime As Integer

#End Region

#Region "プロパティ"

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

        '--------------------------------------------------------------------------
        '制限時間
        '--------------------------------------------------------------------------
        Private _limitTime As Integer

        ''' <summary>
        ''' 制限時間をセットする。
        ''' 設定は任意で、設定されていれば処理の途中でも終了する。
        ''' 単位は、1000=1秒。
        ''' </summary>
        Public WriteOnly Property limitTime() As Integer
            Set(ByVal value As Integer)
                _limitTime = value
            End Set
        End Property

        Private _IsTimeOver As Boolean = False
        ''' <summary>
        ''' 制限時間を設定している場合、制限時間をオーバーしていたらtrue。
        ''' </summary>
        Public ReadOnly Property IsTimeOver() As Boolean
            Get
                Return _IsTimeOver
            End Get
        End Property

        Private _exception As Exception
        ''' <summary>
        ''' 例外エラー。
        ''' 例外のスローが出来ない為、例外エラー発生時はここに格納される。
        ''' </summary>
        Public ReadOnly Property Exception() As Exception
            Get
                Return _exception
            End Get
        End Property

#End Region

#Region "このフォームを閉じれなくする"

        '以下だとコンパイル時エラー発生する
        'protected override CreateParams CreateParams
        '{
        '    get
        '    {
        '        const int CS_NOCLOSE = 0x200;
        '        CreateParams createParams = base.CreateParams;
        '        CreateParams.ClassStyle |= CS_NOCLOSE;
        '        return base.CreateParams;
        '    }
        '}

        '以下だとコンパイルが通る
        Protected Overrides Sub WndProc(ByRef m As Message)
            Const WM_SYSCOMMAND As Integer = &H112
            Const SC_CLOSE As Integer = &HF060

            If m.Msg = WM_SYSCOMMAND And m.WParam.ToInt32() = SC_CLOSE Then
                Return
            End If

            MyBase.WndProc(m)
        End Sub

#End Region

#Region "イベント　フォームロード処理"

        Private Sub frmWait_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

            '処理開始
            Me.BackgroundWorker1.RunWorkerAsync()

            'タイマー　0.5秒間隔に設定
            Me.Timer1.Interval = 500
            Me.Timer1.Enabled = True
        End Sub

#End Region

#Region "イベント　バックグランドワーカー起動処理"
        Private Sub BackgroundWorker1_DoWork(ByVal sender As System.Object, ByVal e As System.ComponentModel.DoWorkEventArgs) Handles BackgroundWorker1.DoWork
            '呼び出し元では参照できないので不要
            'e.Result = m_proc()

            Try
                '例外エラーの初期化
                _exception = Nothing

                '呼び出し元で参照するのでセット
                If m_proc IsNot Nothing Then
                    m_proc()
                End If

            Catch ex As Exception
                'throwできない様なので、このようにしている
                _exception = ex
            End Try

        End Sub
#End Region

#Region "イベント　バックグランドワーカー終了処理"
        Private Sub BackgroundWorker1_RunWorkerCompleted(ByVal sender As System.Object, ByVal e As System.ComponentModel.RunWorkerCompletedEventArgs) Handles BackgroundWorker1.RunWorkerCompleted
            '処理が終わったら閉じる
            Me.Close()
        End Sub
#End Region

#Region "タイマーの処理"

        Private Sub Timer1_Tick(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Timer1.Tick

            'インターバルの設定時間ごとに、ラベルの表示・非表示が切り替わる
            Me.lblWait.Visible = Not lblWait.Visible
            progressTime += Me.Timer1.Interval

            'リミット時間が設定されている場合
            If _limitTime > 0 Then
                If progressTime > _limitTime Then
                    _IsTimeOver = True
                    Me.Close()
                End If
            End If

        End Sub

#End Region

    End Class

End Namespace
