# Figures

A referenced figure.

![](diagrams/good.svg)

The same figure placed again, which renders once.

![](diagrams/good.svg)

An inline figure in a fence.

```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 360" role="img" aria-labelledby="in-t">
  <title id="in-t">An inline figure in a fence</title>
  <rect width="720" height="360" fill="#FFFFFF"/>
  <rect x="24" y="24" width="300" height="80" fill="#2F5FA0"/>
</svg>
```

A raw inline figure, wide enough to bleed.

<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 200" role="img" aria-labelledby="rw-t">
  <title id="rw-t">A raw inline figure, wide enough to bleed</title>
  <rect width="720" height="200" fill="#FFFFFF"/>
  <rect x="24" y="24" width="300" height="80" fill="#B4261E"/>
</svg>

A slide, which the render check skips.

![](diagrams/slides/slide.svg)

An image line inside a code fence is code, not a figure.

```markdown
![](diagrams/not-a-figure.svg)
```

A fence inside a longer fence is an example, not a figure.

````markdown
```svg
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 720 300"><title>An example</title></svg>
```
````

A slide written with a leading `./`, which is still a slide.

![](./diagrams/slides/slide.svg)

An image line in an indented code block is code.

    ![](diagrams/indented-not-a-figure.svg)

A figure tall enough to reach the height cap.

![](diagrams/tall.svg)

An arrowhead from a marker with its own viewBox, on a label.

![](diagrams/viewbox-arrow.svg)

An arrowhead on a label.

![](diagrams/bad-arrow.svg)
