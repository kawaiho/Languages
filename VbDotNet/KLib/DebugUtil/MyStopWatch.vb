Namespace DebugUtil

    ''' <summary>
    ''' デバッグ時など、時間を計測し出力する
    ''' </summary>
    ''' <remarks></remarks>
    Public Class MyStopWatch

#Region "変数・プロパティ"

        Private Shared m_stopWatch As Stopwatch = New Stopwatch
        Private Shared m_title As String = String.Empty
        Private Shared staFileName As String = String.Empty
        Private Shared staMethod As String = String.Empty
        Private Shared staLine As Integer
        Private Shared endFileName As String = String.Empty
        Private Shared endMethod As String = String.Empty
        Private Shared endLine As Integer

        'ストップウォッチの使用状態
        Private Shared _Status As StopWatchStatus = StopWatchStatus.TimeStop

        'ストップウォッチの使用状態の列挙型
        Private Enum StopWatchStatus
            TimeStart      'スタートしている
            TimeStop       '使用されてない
        End Enum

        '出力するかどうか、出力方法の列挙型
        Public Enum Output
            Console      'コンソール出力する
            NotConsole   'コンソール出力しない
        End Enum

        '計測結果のメッセージ
        Private Shared _Message As String = String.Empty
        Public Shared ReadOnly Property Message() As String
            Get
                Return _Message
            End Get
        End Property

#End Region

        ''' <summary>
        ''' 計測を開始する
        ''' </summary>
        ''' <param name="title">計測の名称</param>
        ''' <param name="st">スタックフレーム(省略可能)</param>
        Public Overloads Shared Sub TimeStart(ByVal title As String, ByVal st As StackFrame)
            TimeStartMethod(title, st)
        End Sub

        Public Overloads Shared Sub TimeStart(ByVal title As String)
            TimeStartMethod(title, Nothing)
        End Sub

        Private Shared Sub TimeStartMethod(ByVal title As String, ByVal st As StackFrame)

            'Stopされてない状態でStartされた
            If _Status = StopWatchStatus.TimeStart Then
                Console.WriteLine("Startメソッドが連続で呼び出されている為、ストップしてスタートします。")
                TimeStopMethod(Nothing, Output.Console)
            End If

            '初期化する
            MyReset()

            m_title = title

            If st IsNot Nothing Then
                staFileName = System.IO.Path.GetFileName(st.GetFileName)
                staMethod = st.GetMethod.Name
                staLine = st.GetFileLineNumber
            Else
                staFileName = "スタート指定なし"
                staMethod = ""
                staLine = -1
            End If

            m_stopWatch.Start()

            _Status = StopWatchStatus.TimeStart

        End Sub

        ''' <summary>
        ''' 計測を終了する
        ''' </summary>
        ''' <param name="st">スタックフレーム(省略可能)</param>
        Public Overloads Shared Sub TimeStop(ByVal st As StackFrame)
            TimeStopMethod(st, Output.Console)
        End Sub

        Public Overloads Shared Sub TimeStop()
            TimeStopMethod(Nothing, Output.Console)
        End Sub

        Public Overloads Shared Sub TimeStop(ByVal st As StackFrame, ByVal output As Output)
            TimeStopMethod(st, output)
        End Sub

        Public Overloads Shared Sub TimeStop(ByVal output As Output)
            TimeStopMethod(Nothing, output)
        End Sub

        Private Shared Sub TimeStopMethod(ByVal st As StackFrame, ByVal output As Output)

            If _Status = StopWatchStatus.TimeStop Then
                _Message = "スタートしていません。"

            Else
                m_stopWatch.Stop()

                If st IsNot Nothing Then
                    endFileName = System.IO.Path.GetFileName(st.GetFileName)
                    endMethod = st.GetMethod.Name
                    endLine = st.GetFileLineNumber
                Else
                    endFileName = "ストップ指定なし"
                    endMethod = ""
                    endLine = -1
                End If

                Dim sb As StringBuilder = New StringBuilder
                sb.Append("◆時間計測◆")
                sb.Append(" ●").Append(m_title)
                sb.Append(" ●").Append(m_stopWatch.Elapsed)
                sb.Append(" ●").Append(staFileName).Append("(").Append(staLine).Append(")").Append(" ").Append(staMethod)
                sb.Append(" ～ ").Append(endFileName).Append("(").Append(endLine).Append(")").Append(" ").Append(endMethod)

                _Message = sb.ToString
                _Status = StopWatchStatus.TimeStop

            End If

            If output = MyStopWatch.Output.Console Then
                Console.WriteLine(Message)
            End If

        End Sub

        '変数の初期化
        Private Shared Sub MyReset()

            m_stopWatch.Reset()

            m_title = String.Empty

            staFileName = String.Empty
            staMethod = String.Empty
            staLine = 0
            endFileName = String.Empty
            endMethod = String.Empty
            endLine = 0

            _Message = String.Empty
            _Status = StopWatchStatus.TimeStop

        End Sub

    End Class

End Namespace
