shader_type canvas_item;
render_mode unshaded;

// Atlas UVs use the coordinates of the full reference, not the cropped rectangle.
void fragment() {
 float right = 1.0 - smoothstep(.333, .36, UV.x);
 float bottom = 1.0 - smoothstep(.286, .32, UV.y);
 COLOR.a *= right * bottom;
}
