Namespace Util

    ''' <summary>
    ''' 数学関数
    ''' </summary>
    ''' <remarks></remarks>
    Public Class MathUtil

        ''' <summary>
        ''' 指定の位になるように四捨五入して返す
        ''' </summary>
        ''' <param name="dValue"></param>
        ''' <param name="iDigits">小数部分なしで返す場合は iDigits = 0</param>
        ''' <returns></returns>
        ''' <remarks></remarks>
        Public Function ToHalfAdjust(ByVal dValue As Double, ByVal iDigits As Integer) As Double

            Dim dCoef As Double = System.Math.Pow(10, iDigits)

            If dValue > 0 Then
                Return System.Math.Floor((dValue * dCoef) + 0.5) / dCoef
            Else
                Return System.Math.Ceiling((dValue * dCoef) - 0.5) / dCoef
            End If

        End Function

        ''' <summary>
        '''     指定した精度の数値に切り上げします。
        ''' </summary>
        ''' <param name="dValue">
        '''     丸め対象の倍精度浮動小数点数。
        ''' </param>
        ''' <param name="iDigits">
        '''     戻り値の有効桁数の精度。
        ''' </param>
        ''' <returns>
        '''     iDigits に等しい精度の数値に切り上げられた数値。
        ''' </returns>
        Public Function ToRoundUp(ByVal dValue As Double, ByVal iDigits As Integer) As Double
            Dim dCoef As Double = System.Math.Pow(10, iDigits)

            If dValue > 0 Then
                Return System.Math.Ceiling(dValue * dCoef) / dCoef
            Else
                Return System.Math.Floor(dValue * dCoef) / dCoef
            End If
        End Function

    End Class

End Namespace
