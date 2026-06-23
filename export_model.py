from ultralytics import YOLO

# 1. Load the model (this will automatically download the standard YOLOv8 nano model)
model = YOLO('yolov8n.pt') 

# 2. Export it to TFLite format
model.export(format='tflite')