# The height cap

A tall figure. At the column's 6.0in its 8px labels would print at 11.5pt, but
the 6.9in height cap holds it to 3.45in across, and they print at 6.6pt.

![](diagrams/tall-cramped.svg)

The same shape drawn inline, with 7px labels: 10.1pt at the column, 5.8pt under
the cap.

```svg
<svg xmlns="http://www.w3.org/2000/svg"
     viewBox="0 0 300 600" role="img" aria-labelledby="in-t">
  <title id="in-t">An inline tall figure the cap shrinks</title>
  <rect width="300" height="600" fill="#FFFFFF"/>
  <rect x="10" y="10" width="280" height="580"
        fill="#EBF0F6" stroke="#2F5FA0" stroke-width="2"/>
  <text x="20" y="40" font-family="sans-serif"
        font-size="7" fill="#1A1A1A">InlineCrampedLabel</text>
</svg>
```

A tall figure with 12px labels, which print at 9.9pt under the cap and pass.

![](diagrams/tall-clear.svg)

A wide figure. At 2.6:1 it stands 2.7in high across 7.0in, nowhere near its
6.4in cap, so its 16px labels print at 7.8pt, measured at the full 7.0in.

![](diagrams/wide.svg)

A tall slide. A slide has no height cap, so its 12px labels print at 10.7pt at
the slide column's 62% of the measure.

![](diagrams/slides/tall-slide.svg)
