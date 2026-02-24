Public Class MessageTest

    Public Shared Sub Run()

        Debug.WriteLine(KLib.KConst.Message.InputError.MSG001)
        Debug.WriteLine(String.Format(KLib.KConst.Message.InputErrorArg.MSG001, 10))

    End Sub

End Class
