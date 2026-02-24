Namespace App

    ''' <summary>
    ''' カスタムの Forms コレクションを作成する
    ''' </summary>
    ''' <remarks>
    ''' <newpara>
    ''' vb.netには組み込みのFormsコレクションが無いため、自作している
    ''' </newpara>
    ''' <newpara>
    ''' 引用元はMicrosoft サポートオンライン
    ''' </newpara>
    ''' </remarks>
    Public Class FormsCollection
        Inherits CollectionBase

        Public Shadows Function Add(ByVal FormObject As Form) As Form
            MyBase.List.Add(FormObject)
            Return FormObject
        End Function

        Public Shadows Sub Remove(ByVal FormObject As Form)
            If MyBase.List.Contains(FormObject) Then
                MyBase.List.Remove(FormObject)
            End If
        End Sub

    End Class

End Namespace
