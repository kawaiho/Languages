Public Class DWTest

    'DataTable
    Private Sub Button1_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button1.Click

        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.DataTable)
        Console.WriteLine("---------------------------------")
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.DataTableRandom)

    End Sub

    'ArrayList
    Private Sub Button2_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button2.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.ArrayList)
    End Sub

    'ArrayList2
    Private Sub Button11_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button11.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.ArrayList2)
    End Sub

    'Hashtable
    Private Sub Button3_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button3.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.Hashtable)
    End Sub

    'Dictionary_SS
    Private Sub Button4_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button4.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.Dictionary_SS)
    End Sub

    'Dictionary_ItoSS
    Private Sub Button5_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button5.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.Dictionary_ItoSS)
    End Sub

    'List_S
    Private Sub Button6_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button6.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.List_S)
    End Sub

    'ListofList
    Private Sub Button7_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button7.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.ListofList)
    End Sub

    'Dictionary_IS
    Private Sub Button8_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button8.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.Dictionary_IS)
    End Sub

    'コントロール
    Private Sub Button9_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button9.Click
        KLib.DebugUtil.Dw.Out(Me)
    End Sub

    'データセット
    Private Sub Button10_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button10.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.DataSet)
    End Sub

    '列挙型
    Private Sub Button13_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button13.Click
        KLib.DebugUtil.Dw.Out(GetType(TelephoneKey))
    End Sub

    '例外情報
    Private Sub Button12_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button12.Click

        Dim file As String = "c:\test.txt"

        Try
            Test(file)

        Catch ex As MyErrorException
            KLib.DebugUtil.Dw.Out(ex)

        Catch ex As ParameterErrorException
            KLib.DebugUtil.Dw.Out(ex)
            If ex.InnerException IsNot Nothing Then
                KLib.DebugUtil.Dw.Out(ex)
            End If

        Catch ex As DBErrorException
            KLib.DebugUtil.Dw.Out(ex)
            If ex.InnerException IsNot Nothing Then
                KLib.DebugUtil.Dw.Out(ex)
            End If

        Catch ex As Exception
            KLib.DebugUtil.Dw.Out(ex)

        End Try

    End Sub

    Private Sub Test(ByVal file As String)

        '内部例外を発生させる
        System.IO.File.Copy(file, file)

        '自作例外を発生させる
        If Dir(file) = "" Then
            Throw New MyErrorException("ファイルがありません。")
        End If

        '自作例外を発生させる(内部例外もつける)
        Try
            FileOpen(1, file, OpenMode.Input)

        Catch ex As System.IO.FileNotFoundException
            Throw New ParameterErrorException("パラメータエラーです。", ex)

        End Try

        '自作例外を発生させる(内部例外、追加情報あり)
        Dim exDb As New DBErrorException("データベースエラー", New Exception)
        'Dim exDb As New DBErrorException("データベースエラー") 'innerExceptionなし
        exDb.Data.Add("SQL", "SELECT * FROM TABLE")
        exDb.Data.Add("SQL2", "SELECT * FROM TABLE2")
        Throw exDb

    End Sub

    Class MyErrorException
        Inherits Exception
        Public Sub New(ByVal msg As String)
            MyBase.New(msg)
        End Sub
    End Class

    Class ParameterErrorException
        Inherits Exception
        Public Sub New(ByVal msg As String, ByVal innerException As Exception)
            MyBase.New(msg, innerException)
        End Sub
    End Class

    Class DBErrorException
        Inherits Exception
        Public Sub New(ByVal msg As String, Optional ByVal innerException As Exception = Nothing)
            MyBase.New(msg, innerException)
        End Sub
    End Class


    '電話番号のキー
    Private Enum TelephoneKey
        satou     '佐藤さん
        yamada    '山田さん
        suzuki    '鈴木さん
    End Enum

    '配列
    Private Sub Button14_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button14.Click
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.ArrInt)
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.ArrStr)
    End Sub

    '２次元配列
    Private Sub Button15_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button15.Click

        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.Arr2Int)
        KLib.DebugUtil.Dw.Out(KLib.DebugUtil.MakeData.Arr2Str)

    End Sub

#Region "Public Method"

    '整形版コンソール出力
    Private Sub Button16_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button16.Click

        Dim str As String = "Tom"
        Dim int As Integer = 999
        KLib.DebugUtil.Dw.ShowMemberInfo(str)
        KLib.DebugUtil.Dw.ShowMemberInfo(str, "", 2)
        KLib.DebugUtil.Dw.ShowMemberInfo(str, "名前", 2)

        KLib.DebugUtil.Dw.ShowMemberInfo(int)
        KLib.DebugUtil.Dw.ShowMemberInfo(int, "", 4)
        KLib.DebugUtil.Dw.ShowMemberInfo(int, "ナンバー", 4)

    End Sub

    Private Sub Button17_Click(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles Button17.Click
        KLib.DebugUtil.Dw.MethodInfo = AddressOf TestMethod
    End Sub

    Private Sub TestMethod()
    End Sub

#End Region

End Class
