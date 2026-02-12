//
//  SocialMediaDashboardView.swift
//  GeoFenceDemo
//
//  Created by Ramone Hayes on 2/12/26.
//

import SwiftUI

struct SocialMediaDashboardView: View {
    @StateObject private var vm = SocialMediaViewModel()
    
    var body: some View {
        TabView {
            DashboardHomeView(vm: vm)
                .tabItem {
                    Label("Dashboard", systemImage: "chart.bar.fill")
                }
            
            CampaignsManagementView(vm: vm)
                .tabItem {
                    Label("Campaigns", systemImage: "map.fill")
                }
            
            PerformanceAnalyticsView(vm: vm)
                .tabItem {
                    Label("Analytics", systemImage: "chart.line.uptrend.xyaxis")
                }
            
            ActivityLogView(vm: vm)
                .tabItem {
                    Label("Activity", systemImage: "list.bullet")
                }
        }
        .onAppear {
            vm.requestPermissions()
        }
    }
}

#Preview {
    SocialMediaDashboardView()
}
