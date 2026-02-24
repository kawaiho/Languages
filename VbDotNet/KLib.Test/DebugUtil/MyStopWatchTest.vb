Public Class MyStopWatchTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        KLib.DebugUtil.MyStopWatch.TimeStart("計測１", New StackFrame(True))
        System.Threading.Thread.Sleep(1000)
        KLib.DebugUtil.MyStopWatch.TimeStop(New StackFrame(True), KLib.DebugUtil.MyStopWatch.Output.Console)

        KLib.DebugUtil.MyStopWatch.TimeStart("計測２")
        System.Threading.Thread.Sleep(1000)
        KLib.DebugUtil.MyStopWatch.TimeStop(New StackFrame(True))

        KLib.DebugUtil.MyStopWatch.TimeStart("計測３")
        System.Threading.Thread.Sleep(1000)
        KLib.DebugUtil.MyStopWatch.TimeStop()

        KLib.DebugUtil.MyStopWatch.TimeStart("計測４", New StackFrame(True))
        System.Threading.Thread.Sleep(1000)
        KLib.DebugUtil.MyStopWatch.TimeStop(New StackFrame(True), KLib.DebugUtil.MyStopWatch.Output.NotConsole)
        Console.WriteLine(KLib.DebugUtil.MyStopWatch.Message)

        KLib.DebugUtil.MyStopWatch.TimeStart("計測５")
        System.Threading.Thread.Sleep(1000)
        KLib.DebugUtil.MyStopWatch.TimeStop()

        KLib.DebugUtil.MyStopWatch.TimeStop(New StackFrame(True))

        KLib.DebugUtil.MyStopWatch.TimeStart("計測６")
        System.Threading.Thread.Sleep(1000)

        KLib.DebugUtil.MyStopWatch.TimeStart("計測７", New StackFrame(True))
        System.Threading.Thread.Sleep(1000)
        KLib.DebugUtil.MyStopWatch.TimeStop(New StackFrame(True))

        'ライブラリを使用しないで使ってみる
        Dim m_stopWatch As Stopwatch = New Stopwatch
        m_stopWatch.Start()
        System.Threading.Thread.Sleep(10000)
        m_stopWatch.Stop()

        Dim m As New KLib.Util.MathUtil
        Dim s As Double
        s = m.ToHalfAdjust(m_stopWatch.ElapsedMilliseconds, -3)
        Dim i As Long = CLng(s) \ 1000
        Console.WriteLine("何秒かかったか：" & i)

    End Sub

End Class
