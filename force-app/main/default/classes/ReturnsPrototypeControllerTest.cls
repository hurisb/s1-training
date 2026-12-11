@IsTest
private class ReturnsPrototypeControllerTest {
    @TestSetup
    static void createDemoData() {
        Date demoAsOfDate = Date.newInstance(2026, 12, 11);
        Pinewick_Demo_Account__c brightline = new Pinewick_Demo_Account__c(
            Account_Terms__c = 'Net 30',
            Buyer_Name__c = 'Carla Mendes',
            Restocking_Fee_Pct__c = 0
        );
        brightline.put('Name', 'Brightline Mechanical');
        Pinewick_Demo_Account__c standardAccount = new Pinewick_Demo_Account__c(
            Account_Terms__c = 'Net 30'
        );
        standardAccount.put('Name', 'Keller Facilities Group (standard fee unverified)');
        insert new List<Pinewick_Demo_Account__c>{ brightline, standardAccount };

        Pinewick_Demo_Order__c demoOrder = new Pinewick_Demo_Order__c(Demo_Account__c = brightline.Id);
        insert demoOrder;

        insert new List<Pinewick_Demo_Order_Line__c>{
            new Pinewick_Demo_Order_Line__c(
                Demo_Order__c = demoOrder.Id,
                Product_Name__c = 'Fittings',
                Category_Code__c = 'FST',
                Shipped_Quantity__c = 50,
                Unit_Of_Measure__c = 'each',
                Ship_Date__c = demoAsOfDate.addDays(-12),
                Hazmat__c = false
            ),
            new Pinewick_Demo_Order_Line__c(
                Demo_Order__c = demoOrder.Id,
                Product_Name__c = 'Aerosol lubricant',
                Category_Code__c = 'CHM',
                Shipped_Quantity__c = 4,
                Unit_Of_Measure__c = 'cases',
                Ship_Date__c = demoAsOfDate.addDays(-12),
                Hazmat__c = true
            ),
            new Pinewick_Demo_Order_Line__c(
                Demo_Order__c = demoOrder.Id,
                Product_Name__c = 'Cordless drill',
                Category_Code__c = 'PWR',
                Shipped_Quantity__c = 1,
                Unit_Of_Measure__c = 'each',
                Ship_Date__c = demoAsOfDate.addDays(-40),
                Hazmat__c = false
            ),
            new Pinewick_Demo_Order_Line__c(
                Demo_Order__c = demoOrder.Id,
                Product_Name__c = 'Cut-to-length hose',
                Category_Code__c = 'CTL',
                Shipped_Quantity__c = 30,
                Unit_Of_Measure__c = 'ft',
                Ship_Date__c = demoAsOfDate.addDays(-12),
                Hazmat__c = false
            ),
            new Pinewick_Demo_Order_Line__c(
                Demo_Order__c = demoOrder.Id,
                Product_Name__c = 'Fittings (second source line)',
                Category_Code__c = 'FST',
                Shipped_Quantity__c = 10,
                Unit_Of_Measure__c = 'each',
                Ship_Date__c = demoAsOfDate.addDays(-12),
                Hazmat__c = false
            )
        };
    }

    private static ReturnsPrototypeController.DemoScenario loadFixtureScenario() {
        Pinewick_Demo_Account__c brightline = [
            SELECT Id FROM Pinewick_Demo_Account__c WHERE Name = 'Brightline Mechanical' LIMIT 1
        ];
        Pinewick_Demo_Order__c demoOrder = [
            SELECT Id, Name FROM Pinewick_Demo_Order__c WHERE Demo_Account__c = :brightline.Id LIMIT 1
        ];
        ReturnsPrototypeController.testOrderName = demoOrder.Name;
        ReturnsPrototypeController.testExpectedLineNamesByProduct = fixtureLineNamesByProduct(demoOrder.Id);
        return ReturnsPrototypeController.loadScenario();
    }

    private static Map<String, String> fixtureLineNamesByProduct(Id demoOrderId) {
        Map<String, String> lineNamesByProduct = new Map<String, String>();
        for (Pinewick_Demo_Order_Line__c line : [
            SELECT Name, Product_Name__c
            FROM Pinewick_Demo_Order_Line__c
            WHERE Demo_Order__c = :demoOrderId
        ]) {
            lineNamesByProduct.put(line.Product_Name__c, line.Name);
        }
        return lineNamesByProduct;
    }

    @IsTest
    static void loadsSeededScenarioAndEvaluatesEachSourceLine() {
        Test.startTest();
        ReturnsPrototypeController.DemoScenario scenario = loadFixtureScenario();
        Test.stopTest();
        Pinewick_Demo_Account__c brightline = [
            SELECT Id FROM Pinewick_Demo_Account__c WHERE Name = 'Brightline Mechanical' LIMIT 1
        ];
        Pinewick_Demo_Order__c demoOrder = [
            SELECT Id FROM Pinewick_Demo_Order__c WHERE Demo_Account__c = :brightline.Id LIMIT 1
        ];
        Map<String, String> expectedLineNamesByProduct = fixtureLineNamesByProduct(demoOrder.Id);

        System.assertEquals('Brightline Mechanical', scenario.account.name);
        System.assertEquals('Carla Mendes', scenario.account.buyer);
        System.assertEquals('Net 30', scenario.account.terms);
        System.assertEquals(0, scenario.account.restockingFeePercent);
        System.assertEquals('confirmed', scenario.account.restockingFeeState);
        System.assertEquals(null, scenario.standardAccount.restockingFeePercent);
        System.assertEquals('unknown', scenario.standardAccount.restockingFeeState);
        System.assertNotEquals(null, scenario.orderName);
        System.assertEquals(30, scenario.returnWindowDays);
        System.assertEquals('2026-12-11', scenario.evaluationDateText);
        System.assertEquals(5, scenario.lines.size());
        Set<String> returnedLineNames = new Set<String>();
        for (ReturnsPrototypeController.DemoLine line : scenario.lines) {
            returnedLineNames.add(line.lineName);
        }
        System.assertEquals(5, returnedLineNames.size());
        System.assertEquals(new Set<String>(expectedLineNamesByProduct.values()), returnedLineNames);

        Map<String, ReturnsPrototypeController.DemoLine> linesByProduct = new Map<String, ReturnsPrototypeController.DemoLine>();
        for (ReturnsPrototypeController.DemoLine line : scenario.lines) {
            linesByProduct.put(line.productName, line);
            System.assertNotEquals(null, line.lineName);
        }
        System.assertEquals(expectedLineNamesByProduct.get('Fittings'), linesByProduct.get('Fittings').lineName);
        System.assertEquals(expectedLineNamesByProduct.get('Fittings (second source line)'), linesByProduct.get('Fittings (second source line)').lineName);
        System.assertEquals(true, linesByProduct.get('Fittings').eligible);
        System.assertEquals(true, linesByProduct.get('Aerosol lubricant').eligible);
        System.assertEquals(true, linesByProduct.get('Aerosol lubricant').requiresDropoff);
        System.assertEquals(false, linesByProduct.get('Cordless drill').eligible);
        System.assertEquals(Label.ReturnPrototype_OutsideWindow.replace('{0}', '30'), linesByProduct.get('Cordless drill').ineligibleReason);
        System.assertEquals(false, linesByProduct.get('Cut-to-length hose').eligible);
        System.assertEquals(Label.ReturnPrototype_NonreturnableReason, linesByProduct.get('Cut-to-length hose').ineligibleReason);
        System.assertEquals(10, linesByProduct.get('Fittings (second source line)').shippedQuantity);
        System.assertNotEquals(linesByProduct.get('Fittings').id, linesByProduct.get('Fittings (second source line)').id);
    }

    @IsTest
    static void rejectsLinesOutsideTheApprovedFiveLineScenario() {
        Pinewick_Demo_Account__c brightline = [
            SELECT Id FROM Pinewick_Demo_Account__c WHERE Name = 'Brightline Mechanical' LIMIT 1
        ];
        Pinewick_Demo_Order__c demoOrder = [
            SELECT Id, Name FROM Pinewick_Demo_Order__c WHERE Demo_Account__c = :brightline.Id LIMIT 1
        ];
        ReturnsPrototypeController.DemoScenario baseline = loadFixtureScenario();
        System.assertEquals(5, baseline.lines.size(), 'The test fixture must load successfully before adding a line.');
        System.assertNotEquals(null, demoOrder.Name, 'The fixture order should have its generated name before line setup.');
        insert new Pinewick_Demo_Order_Line__c(
            Demo_Order__c = demoOrder.Id,
            Product_Name__c = 'Unapproved extra line',
            Category_Code__c = 'FST',
            Shipped_Quantity__c = 1,
            Unit_Of_Measure__c = 'each',
            Ship_Date__c = Date.newInstance(2026, 12, 10),
            Hazmat__c = false
        );

        Boolean rejected = false;
        try {
            loadFixtureScenario();
        } catch (AuraHandledException error) {
            rejected = true;
        }
        System.assertEquals(true, rejected, 'The loader should fail closed instead of adding extra lines to the approved demo.');
    }

    @IsTest
    static void rejectsUnexpectedBrightlineOrderName() {
        Pinewick_Demo_Account__c brightline = [
            SELECT Id FROM Pinewick_Demo_Account__c WHERE Name = 'Brightline Mechanical' LIMIT 1
        ];
        Pinewick_Demo_Order__c demoOrder = [
            SELECT Id, Name FROM Pinewick_Demo_Order__c WHERE Demo_Account__c = :brightline.Id LIMIT 1
        ];
        ReturnsPrototypeController.testOrderName = demoOrder.Name + '-unexpected';
        ReturnsPrototypeController.testExpectedLineNamesByProduct = fixtureLineNamesByProduct(demoOrder.Id);
        Boolean rejected = false;
        try {
            ReturnsPrototypeController.loadScenario();
        } catch (AuraHandledException error) {
            rejected = true;
        }
        System.assertEquals(true, rejected, 'The demo loader must reject a non-matching order name.');
    }

    @IsTest
    static void rejectsMultipleBrightlineOrders() {
        ReturnsPrototypeController.DemoScenario baseline = loadFixtureScenario();
        System.assertEquals(5, baseline.lines.size(), 'The test fixture must load successfully before adding an order.');
        Pinewick_Demo_Account__c brightline = [
            SELECT Id FROM Pinewick_Demo_Account__c WHERE Name = 'Brightline Mechanical' LIMIT 1
        ];
        insert new Pinewick_Demo_Order__c(Demo_Account__c = brightline.Id);

        Boolean rejected = false;
        try {
            loadFixtureScenario();
        } catch (AuraHandledException error) {
            rejected = true;
        }
        System.assertEquals(true, rejected, 'The demo loader must reject more than one Brightline order.');
    }

    @IsTest
    static void rejectsDuplicateReplacementOfAnApprovedLine() {
        ReturnsPrototypeController.DemoScenario baseline = loadFixtureScenario();
        System.assertEquals(5, baseline.lines.size(), 'The test fixture must load successfully before replacing a line.');
        Pinewick_Demo_Order_Line__c secondFittingsLine = [
            SELECT Id FROM Pinewick_Demo_Order_Line__c
            WHERE Product_Name__c = 'Fittings (second source line)' LIMIT 1
        ];
        delete secondFittingsLine;

        Pinewick_Demo_Order__c demoOrder = [
            SELECT Id, Name FROM Pinewick_Demo_Order__c LIMIT 1
        ];
        insert new Pinewick_Demo_Order_Line__c(
            Demo_Order__c = demoOrder.Id,
            Product_Name__c = 'Fittings',
            Category_Code__c = 'FST',
            Shipped_Quantity__c = 50,
            Unit_Of_Measure__c = 'each',
            Ship_Date__c = Date.newInstance(2026, 12, 11).addDays(-12),
            Hazmat__c = false
        );

        Boolean rejected = false;
        try {
            loadFixtureScenario();
        } catch (AuraHandledException error) {
            rejected = true;
        }
        System.assertEquals(true, rejected, 'The loader must reject a duplicate product line that replaces a different source line.');
    }

    @IsTest
    static void shipAgeBoundaryIncludesDayThirtyAndExcludesDayThirtyOne() {
        Date demoAsOfDate = Date.newInstance(2026, 12, 11);
        Pinewick_Demo_Order_Line__c dayThirty = new Pinewick_Demo_Order_Line__c(
            Category_Code__c = 'FST',
            Product_Name__c = 'Boundary fittings',
            Shipped_Quantity__c = 1,
            Unit_Of_Measure__c = 'each',
            Ship_Date__c = demoAsOfDate.addDays(-30)
        );
        Pinewick_Demo_Order_Line__c dayThirtyOne = dayThirty.clone(false, true, false, false);
        dayThirtyOne.Ship_Date__c = demoAsOfDate.addDays(-31);

        ReturnsPrototypeController.DemoLine eligible = ReturnsPrototypeController.toDemoLine(dayThirty, 1, demoAsOfDate);
        ReturnsPrototypeController.DemoLine ineligible = ReturnsPrototypeController.toDemoLine(dayThirtyOne, 2, demoAsOfDate);

        System.assertEquals(true, eligible.eligible);
        System.assertEquals(30, eligible.daysSinceShip);
        System.assertEquals(false, ineligible.eligible);
        System.assertEquals(Label.ReturnPrototype_OutsideWindow.replace('{0}', '30'), ineligible.ineligibleReason);
    }

    @IsTest
    static void strictLiveLineIdentityRejectsSwappedNamesAndProducts() {
        Pinewick_Demo_Account__c brightline = [
            SELECT Id FROM Pinewick_Demo_Account__c WHERE Name = 'Brightline Mechanical' LIMIT 1
        ];
        Pinewick_Demo_Order__c demoOrder = [
            SELECT Id, Name FROM Pinewick_Demo_Order__c WHERE Demo_Account__c = :brightline.Id LIMIT 1
        ];
        Map<String, String> swappedNamesByProduct = fixtureLineNamesByProduct(demoOrder.Id);
        String fittingsLineName = swappedNamesByProduct.get('Fittings');
        String chemicalLineName = swappedNamesByProduct.get('Aerosol lubricant');
        swappedNamesByProduct.put('Fittings', chemicalLineName);
        swappedNamesByProduct.put('Aerosol lubricant', fittingsLineName);

        ReturnsPrototypeController.testOrderName = demoOrder.Name;
        ReturnsPrototypeController.testExpectedLineNamesByProduct = swappedNamesByProduct;
        Boolean rejected = false;
        try {
            ReturnsPrototypeController.loadScenario();
        } catch (AuraHandledException error) {
            rejected = true;
        }
        System.assertEquals(true, rejected, 'The complete loader must reject a swapped source-line name mapping.');

        Map<String, String> approvedNames = ReturnsPrototypeController.APPROVED_LINE_NAMES_BY_PRODUCT;
        System.assertEquals(true, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0001', 'Fittings', approvedNames, 'Fittings'));
        System.assertEquals(true, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0002', 'Aerosol lubricant', approvedNames, 'Aerosol lubricant'));
        System.assertEquals(true, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0003', 'Cordless drill', approvedNames, 'Cordless drill'));
        System.assertEquals(true, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0004', 'Cut-to-length hose', approvedNames, 'Cut-to-length hose'));
        System.assertEquals(true, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0005', 'Fittings (second source line)', approvedNames, 'Fittings (second source line)'));
        System.assertEquals(false, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0001', 'Aerosol lubricant', approvedNames, 'Aerosol lubricant'));
        System.assertEquals(false, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0002', 'Fittings', approvedNames, 'Fittings'));
        System.assertEquals(false, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0003', 'Cut-to-length hose', approvedNames, 'Cut-to-length hose'));
        System.assertEquals(false, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0004', 'Cordless drill', approvedNames, 'Cordless drill'));
        System.assertEquals(false, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-0005', 'Fittings', approvedNames, 'Fittings'));
        System.assertEquals(false, ReturnsPrototypeController.lineNameMatches('DEMO-LINE-9999', 'Fittings', approvedNames, 'Fittings'));
    }
}
