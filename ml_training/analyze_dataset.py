import os
import json
from pathlib import Path
from PIL import Image
import matplotlib
matplotlib.use('Agg')
import matplotlib.pyplot as plt

PROJECT_ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DATASET_PATH = os.environ.get("PLANTVILLAGE_DIR", r"D:\Downloads\PlantVillage-Dataset-master\PlantVillage-Dataset-master\raw\color")
OUTPUT_DIR = os.path.join(PROJECT_ROOT, "documentation")
os.makedirs(OUTPUT_DIR, exist_ok=True)

def parse_class_name(folder_name):
    """
    Parses class folder format '<Crop>___<Disease>' into human readable crop and disease.
    """
    if "___" in folder_name:
        parts = folder_name.split("___")
        crop = parts[0].replace("_", " ").strip()
        disease = parts[1].replace("_", " ").strip()
    else:
        crop = folder_name.replace("_", " ").strip()
        disease = "Unknown"
    is_healthy = "healthy" in disease.lower()
    return crop, disease, is_healthy

def analyze_dataset(dataset_dir):
    print(f"Inspecting dataset at: {dataset_dir}")
    if not os.path.exists(dataset_dir):
        raise FileNotFoundError(f"Dataset path does not exist: {dataset_dir}")

    folders = sorted([f for f in os.listdir(dataset_dir) if os.path.isdir(os.path.join(dataset_dir, f))])
    
    classes_info = []
    crops = set()
    healthy_classes = []
    disease_classes = []
    
    total_images = 0
    total_corrupted = 0
    
    for folder in folders:
        folder_path = os.path.join(dataset_dir, folder)
        crop, disease, is_healthy = parse_class_name(folder)
        crops.add(crop)
        
        if is_healthy:
            healthy_classes.append(folder)
        else:
            disease_classes.append(folder)
            
        valid_count = 0
        corrupted_count = 0
        
        for file in os.listdir(folder_path):
            file_lower = file.lower()
            if file_lower.endswith(('.jpg', '.jpeg', '.png')):
                total_images += 1
                img_path = os.path.join(folder_path, file)
                try:
                    # Quick integrity check
                    with Image.open(img_path) as img:
                        img.verify()
                    valid_count += 1
                except Exception:
                    corrupted_count += 1
                    total_corrupted += 1
        
        classes_info.append({
            "folder_name": folder,
            "crop": crop,
            "disease": disease,
            "is_healthy": is_healthy,
            "image_count": valid_count,
            "corrupted_count": corrupted_count
        })
        print(f"Processed: {folder} -> {valid_count} valid, {corrupted_count} corrupted")

    # Metrics
    counts = [c["image_count"] for c in classes_info]
    min_count = min(counts) if counts else 0
    max_count = max(counts) if counts else 0
    mean_count = sum(counts) / len(counts) if counts else 0
    imbalance_ratio = max_count / min_count if min_count > 0 else 0
    
    report_data = {
        "dataset_root": dataset_dir,
        "total_classes": len(classes_info),
        "total_crops": len(crops),
        "crop_categories": sorted(list(crops)),
        "total_healthy_classes": len(healthy_classes),
        "healthy_classes": healthy_classes,
        "total_disease_classes": len(disease_classes),
        "disease_classes": disease_classes,
        "total_usable_images": sum(counts),
        "total_corrupted_images": total_corrupted,
        "min_images_per_class": min_count,
        "max_images_per_class": max_count,
        "mean_images_per_class": round(mean_count, 2),
        "imbalance_ratio": round(imbalance_ratio, 2),
        "classes_details": classes_info
    }
    
    # Save JSON report
    json_path = os.path.join(OUTPUT_DIR, "dataset_report.json")
    with open(json_path, "w", encoding="utf-8") as f:
        json.dump(report_data, f, indent=4)
    print(f"Saved dataset JSON report to {json_path}")
    
    # Generate Distribution Chart
    chart_path = os.path.join(OUTPUT_DIR, "dataset_distribution.png")
    plt.figure(figsize=(14, 12))
    
    # Sort by image count descending for visual clarity
    sorted_classes = sorted(classes_info, key=lambda x: x["image_count"])
    labels = [c["folder_name"] for c in sorted_classes]
    values = [c["image_count"] for c in sorted_classes]
    colors = ['#2e7d32' if c["is_healthy"] else '#c62828' for c in sorted_classes]
    
    bars = plt.barh(labels, values, color=colors, edgecolor='none', alpha=0.85)
    plt.xlabel('Number of Images', fontsize=12, fontweight='bold')
    plt.title('PlantVillage Dataset Class Distribution (Green = Healthy, Red = Diseased)', fontsize=14, fontweight='bold', pad=15)
    plt.grid(axis='x', linestyle='--', alpha=0.5)
    
    for bar in bars:
        width = bar.get_width()
        plt.text(width + 20, bar.get_y() + bar.get_height()/2, f'{int(width)}', 
                 va='center', ha='left', fontsize=9, color='#333333')
                 
    plt.xlim(0, max_count * 1.12)
    plt.tight_layout()
    plt.savefig(chart_path, dpi=300)
    plt.close()
    print(f"Saved distribution chart to {chart_path}")
    
    # Generate Markdown Report
    md_path = os.path.join(OUTPUT_DIR, "DATASET_ANALYSIS_REPORT.md")
    with open(md_path, "w", encoding="utf-8") as f:
        f.write("# PlantVillage Dataset Analysis Report\n\n")
        f.write(f"- **Dataset Path**: `{dataset_dir}`\n")
        f.write(f"- **Total Crop Species Identified**: {len(crops)}\n")
        f.write(f"- **Total Classes**: {len(classes_info)}\n")
        f.write(f"- **Disease Classes**: {len(disease_classes)}\n")
        f.write(f"- **Healthy Classes**: {len(healthy_classes)}\n")
        f.write(f"- **Total Usable Images**: {sum(counts)}\n")
        f.write(f"- **Corrupted / Unreadable Images**: {total_corrupted}\n")
        f.write(f"- **Class Imbalance**: Min = {min_count}, Max = {max_count}, Mean = {mean_count:.1f}, Max/Min Ratio = {imbalance_ratio:.2f}x\n\n")
        
        f.write("## Identified Crop Species\n")
        for crop in sorted(crops):
            f.write(f"- {crop}\n")
        f.write("\n")
        
        f.write("## Detailed Class Breakdown\n\n")
        f.write("| No. | Folder Name / Class Label | Crop | Disease / Status | Condition | Image Count |\n")
        f.write("|---|---|---|---|---|---|\n")
        for idx, c in enumerate(classes_info, 1):
            condition = "Healthy" if c["is_healthy"] else "Diseased"
            f.write(f"| {idx} | `{c['folder_name']}` | {c['crop']} | {c['disease']} | {condition} | {c['image_count']} |\n")
        f.write("\n")
        f.write("## Distribution Chart\n")
        f.write("![Dataset Distribution](dataset_distribution.png)\n")
        
    print(f"Saved Markdown report to {md_path}")
    return report_data

if __name__ == "__main__":
    analyze_dataset(DATASET_PATH)
