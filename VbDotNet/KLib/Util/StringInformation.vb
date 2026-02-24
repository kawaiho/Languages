Namespace Util

    Public Class StringInformation

#Region "IsNumeric メソッド"

        ''' -----------------------------------------------------------------------------
        ''' <summary>
        '''     文字列が数値であるかどうかを返します。</summary>
        ''' <param name="stTarget">
        '''     検査対象となる文字列。</param>
        ''' <returns>
        '''     指定した文字列が数値であれば True。それ以外は False。</returns>
        ''' -----------------------------------------------------------------------------
        Public Overloads Shared Function IsNumeric(ByVal stTarget As String) As Boolean
            Return Double.TryParse( _
                  stTarget _
                , System.Globalization.NumberStyles.Any _
                , Nothing _
                , 0.0# _
            )
        End Function

        ''' -----------------------------------------------------------------------------
        ''' <summary>
        '''     オブジェクトが数値であるかどうかを返します。</summary>
        ''' <param name="oTarget">
        '''     検査対象となるオブジェクト。</param>
        ''' <returns>
        '''     指定したオブジェクトが数値であれば True。それ以外は False。</returns>
        ''' -----------------------------------------------------------------------------
        Public Overloads Shared Function IsNumeric(ByVal oTarget As Object) As Boolean
            Return IsNumeric(oTarget.ToString())
        End Function

#End Region

        ''' <summary>
        ''' バイト数を返す
        ''' </summary>
        ''' <param name="aStr"></param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Shared Function GetByteLength(ByVal aStr As String) As Integer

            Dim i As Integer
            Dim iAscCode As Integer
            Dim iCount As Integer

            If Len(aStr) = 0 Then
                Return 0
            End If

            '1文字ずつ処理
            For i = 1 To Len(aStr)
                iCount += 1
                '1文字の文字コード取得（Asc関数でシステム既定の文字コード取得）
                iAscCode = Asc(Mid(aStr, i, 1))
                '※1
                If Len(Hex(iAscCode)) > 2 Then
                    iCount += 1
                End If
            Next

            Return iCount

        End Function


        Protected Overrides Sub Finalize()
            MyBase.Finalize()
        End Sub
    End Class

End Namespace
