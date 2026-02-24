Namespace App

    Public Class AppException

        ''' <summary>
        ''' 例外オブジェクトのInnerExceptionの中に、自作例外クラスが含まれるかどうか調べる
        ''' </summary>
        ''' <param name="ex">調べる対象の例外オブジェクト</param>
        ''' <param name="myType">存在するか調べる例外の型</param>
        ''' <returns>存在するならその例外を返す、存在しないならnothing</returns>
        Public Shared Function GetSameException(ByVal ex As Exception, ByVal myType As Type) As Exception

            If ex Is Nothing Then
                Return Nothing
            End If

            Dim tempEx As Exception = ex

            While True

                If tempEx.GetType Is myType Then
                    Return tempEx
                End If

                If tempEx.InnerException Is Nothing Then
                    Return Nothing
                Else
                    tempEx = tempEx.InnerException
                End If

            End While

            Return Nothing

        End Function

    End Class

    ''' <summary>
    ''' アプリケーション例外クラス
    ''' </summary>
    ''' <remarks>
    ''' プログラムの途中でthrowする場合に使用する
    ''' </remarks>
    Public Class MyApplicationException
        Inherits ApplicationException

        Public Sub New()
            MyBase.New()
        End Sub

        Public Sub New(ByVal msg As String)
            MyBase.New(msg)
        End Sub

    End Class

    '**************************************************************************************************
    '名称　　：自作例外
    '概要　　：この例外クラスは原則、処理継続しない場合に用いる
    '引数　　：
    '説明　　：innerExceptionは例外発生行を特定する為に利用する
    '**************************************************************************************************
    'Public Class AppException
    '    Inherits ApplicationException

    '    'メッセージが不要な場合は String.Empty を渡してやる
    '    Public Sub New(ByVal msg As String, ByVal innerException As Exception)
    '        MyBase.New(msg, innerException)
    '    End Sub

    '    'メッセージが不要な場合に使用する
    '    Public Sub New(ByVal innerException As Exception)
    '        MyBase.New(String.Empty, innerException)
    '    End Sub

    '    'プログラムの途中でthrowする場合に使用する
    '    Public Sub New(ByVal msg As String)
    '        MyBase.New(msg)
    '    End Sub

    'End Class

    '■アプリケーション例外（処理継続する）
    '******************************************************************************
    '名称　　：アプリケーション例外（入力チェック）
    '概要　　：フォームへの入力チェックに利用する
    '引数　　：msgには"数字を入力してください。"など
    '　　　　　ctrsは入力エラーである全てのコントロールリスト
    '******************************************************************************
    'フォームへの入力時のエラー
    Public Class FormCtrCheckException
        Inherits ApplicationException

        Private _controls As List(Of Windows.Forms.Control) = Nothing

        Public ReadOnly Property controls() As List(Of Windows.Forms.Control)
            Get
                Return _controls
            End Get
        End Property

        Public Sub New(ByVal msg As String, ByVal ctrs As List(Of Windows.Forms.Control))
            MyBase.New(msg)
            _controls = ctrs
        End Sub

    End Class

End Namespace
