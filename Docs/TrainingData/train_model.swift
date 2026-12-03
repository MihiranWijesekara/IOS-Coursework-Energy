#!/usr/bin/env swift
//
//  train_model.swift
//  EnergyLens Create ML Training Script (macOS)
//  Usage: swift Docs/TrainingData/train_model.swift
//

import Foundation
#if canImport(CreateML)
import CreateML

let csvURL = URL(fileURLWithPath: "Docs/TrainingData/energy_training_data.csv")
let outputURL = URL(fileURLWithPath: "ios-final-coursework/Models/EnergyBillPredictor.mlmodel")

do {
    let dataTable = try MLDataTable(contentsOf: csvURL)
    let (trainingData, testingData) = dataTable.randomSplit(by: 0.8, seed: 42)
    let regressor = try MLRegressor(trainingData: trainingData, targetColumn: "nextMonthKWh")
    let evalMetrics = regressor.evaluation(on: testingData)
    print("EnergyBillPredictor RMSE: \(evalMetrics.rootMeanSquaredError)")
    try regressor.write(to: outputURL)
    print("Saved compiled-ready model to \(outputURL.path)")
} catch {
    print("Training failed: \(error.localizedDescription)")
}
#else
print("CreateML framework is only available on macOS.")
#endif
