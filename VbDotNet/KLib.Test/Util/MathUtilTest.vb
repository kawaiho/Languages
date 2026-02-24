Public Class MathUtilTest

    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        Dim c As New KLib.Util.MathUtil
        Console.WriteLine(c.ToHalfAdjust(0.55, 0))
        Console.WriteLine(c.ToHalfAdjust(0.45, 0))
        Console.WriteLine(c.ToHalfAdjust(0.54, 1))
        Console.WriteLine(c.ToHalfAdjust(0.55, 1))
        Console.WriteLine(c.ToHalfAdjust(0.55, 2))
        Console.WriteLine(c.ToHalfAdjust(0.55, 5))
        Console.WriteLine(c.ToHalfAdjust(0.55, -2))

    End Sub

    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click

        Dim c As New KLib.Util.MathUtil
        Console.WriteLine(c.ToRoundUp(1.34, 1))
        Console.WriteLine(c.ToRoundUp(1.5, 0))
        Console.WriteLine(c.ToRoundUp(0, 0))
        Console.WriteLine(c.ToRoundUp(-1.1, 0))
        Console.WriteLine(c.ToRoundUp(-10.0, 0))
        Console.WriteLine(c.ToRoundUp(-10.1, 0))
        Console.WriteLine(c.ToRoundUp(-10.39, 1))

    End Sub

End Class