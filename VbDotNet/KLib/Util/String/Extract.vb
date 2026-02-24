Namespace Util.String

    ''' <summary>
    ''' 文字列の抜き出し
    ''' </summary>
    ''' <remarks></remarks>
    Public Class Extract

        ''' <summary>
        ''' 部分文字列を抜き出して返す。
        ''' System.String.Substringは、範囲外を指定した時例外が発生する為、それを回避するメソッド。
        ''' </summary>
        ''' <param name="moji">対象文字列</param>
        ''' <param name="startIndex">開始文字位置</param>
        ''' <param name="length">抜き出したい長さ</param>
        ''' <returns>部分文字列</returns>
        Public Function Substring( _
          ByVal moji As String _
        , ByVal startIndex As Integer _
        , Optional ByVal length As Integer = Nothing) _
        As String

            Try
                Dim mojiLen As Integer = moji.Length

                If startIndex > mojiLen Then
                    Return ""
                End If

                If length = Nothing Then
                    Return moji.Substring(startIndex)
                End If

                If startIndex + length > mojiLen Then
                    Return moji.Substring(startIndex)
                End If

                Return moji.Substring(startIndex, length)

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        ''' <summary>
        ''' 文字列の末尾の数値を返す
        ''' </summary>
        ''' <param name="moji"></param>
        ''' <returns>Nullable型のintegerの為、返す数値が無ければ nothing を返す</returns>
        ''' <remarks>全角数字にも対応</remarks>
        Public Function GetTailNumber(ByVal moji As String) As Nullable(Of Int32)

            Try
                Dim rtn As Integer
                Dim tmp As String = String.Empty
                Dim i As Integer

                If moji.Length = 0 Then
                    Return Nothing

                Else
                    For i = 0 To moji.Length - 1

                        tmp = moji.Substring(moji.Length - i - 1, 1)

                        If IsNumeric(tmp) Then
                            rtn += CInt(tmp) * CInt((10 ^ i))
                        Else
                            Exit For
                        End If

                    Next

                End If

                If i = 0 Then
                    Return Nothing
                Else
                    Return rtn
                End If

            Catch ex As Exception
                Throw ex
            End Try

        End Function

        Public Sub GetDecimalSplit(ByVal target As Decimal, ByRef int As Integer, ByRef dec As Integer)
            '1234.56

            Dim strTarget As String = target.ToString
            Dim len As Integer = strTarget.Length
            Dim i As Integer = strTarget.IndexOf("."c)

            If i >= 0 Then
                int = CInt(strTarget.Substring(0, i))
                dec = CInt(strTarget.Substring(i + 1))
            Else
                int = CInt(target)
                dec = 0
            End If

            target.ToString.Split("."c)

        End Sub

    End Class

End Namespace

