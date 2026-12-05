"""Small regression fixtures for the sprite import failures seen in playtest."""
import unittest
from PIL import Image, ImageDraw
from build_reference_character_runtime_atlas import _sheet_cels, _fit


class SpriteImportTests(unittest.TestCase):
    def test_cross_quarter_fist_stays_with_its_body(self):
        source = Image.new('RGBA',(320,64))
        draw = ImageDraw.Draw(source)
        colors = [(220,30,30,255),(30,220,30,255),(30,30,220,255),(220,220,30,255)]
        for x,color in zip((8,92,180,270),colors):
            draw.rectangle((x,8,x+24,56),fill=color)
        # An intact arm extends through the old x=80 quarter cut.
        draw.rectangle((20,16,86,22),fill=colors[0])
        # Deliberately detached detail: it must not disappear during import.
        draw.rectangle((298,28,300,30),fill=colors[3])
        poses = _sheet_cels(source,4,1)
        self.assertEqual(poses[0].width,79)
        counts = lambda im: sum(p[3] > 0 for p in im.get_flattened_data())
        self.assertEqual(sum(map(counts,poses)),counts(source))
        for pose,color in zip(poses,colors):
            self.assertEqual({p for p in pose.get_flattened_data() if p[3]}, {color})

    def test_uniform_scale_does_not_shrink_wide_pose(self):
        narrow = Image.new('RGBA',(30,60),(200,30,30,255))
        wide = Image.new('RGBA',(100,60),(200,30,30,255))
        first = _fit(narrow,(160,112),(160,112),1.5)
        second = _fit(wide,(160,112),(160,112),1.5)
        self.assertEqual(first.getbbox()[3]-first.getbbox()[1],90)
        self.assertEqual(second.getbbox()[3]-second.getbbox()[1],90)
        self.assertEqual(second.getbbox()[2]-second.getbbox()[0],150)

    def test_overflow_is_rejected_not_clipped(self):
        with self.assertRaisesRegex(ValueError,'widen the frame'):
            _fit(Image.new('RGBA',(100,60),(200,30,30,255)),(128,112),(128,112),1.5)

    def test_missing_source_figure_is_rejected(self):
        with self.assertRaisesRegex(ValueError,'full figures'):
            _sheet_cels(Image.new('RGBA',(384,224)),4,1)


if __name__ == '__main__':
    unittest.main()
