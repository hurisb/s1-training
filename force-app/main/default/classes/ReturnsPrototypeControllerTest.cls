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
                Product_Name__c = 'Fittings',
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
        return ReturnsPrototypeController.loadScenario();
    }

    private static Pinewick_Demo_Order_Line__c getFittingsLine(Decimal quantity) {
        return [
            SELECT Id, Name, Product_Name__c, Category_Code__c, Shipped_Quantity__c,
                   Unit_Of_Measure__c, Ship_Date__c, Hazmat__c
            FROM Pinewick_Demo_Order_Line__c
            WHERE Product_Name__c = 'Fittings' AND Shipped_Quantity__c = :quantity
            LIMIT 1
        ];
    }

    @IsTest
    static void loadsTwoIdenticalProductsAsSeparateSourceLines() {
        Test.startTest();
        ReturnsPrototypeController.DemoScenario scenario = loadFixtureScenario();
        Test.stopTest();

        System.assertEquals('Brightline Mechanical', scenario.account.name);
        System.assertEquals('Carla Mendes', scenario.account.buyer);
        System.assertEquals('Net 30', scenario.account.terms);
        System.assertEquals(0, scenario.account.restockingFeePercent);
        System.assertEquals('confirmed', scenario.account.restockingFeeState);
        System.assertEquals(null, scenario.standardAccount.restockingFeePercent);
        System.assertEquals('unknown', scenario.standardAccount.restockingFeeState);
        System.assertEquals('2026-12-11', scenario.evaluationDateText);
        System.assertEquals(30, scenario.returnWindowDays);
        System.assertEquals(5, scenario.lines.size());

        Pinewick_Demo_Order__c sourceOrder = [SELECT Id FROM Pinewick_Demo_Order__c LIMIT 1];
        Map<Id, Pinewick_Demo_Order_Line__c> expectedLinesById = new Map<Id, Pinewick_Demo_Order_Line__c>();
        for (Pinewick_Demo_Order_Line__c sourceLine : [
            SELECT Id, Name, Product_Name__c, Category_Code__c, Shipped_Quantity__c,
                   Unit_Of_Measure__c, Ship_Date__c, Hazmat__c
            FROM Pinewick_Demo_Order_Line__c
            WHERE Demo_Order__c = :sourceOrder.Id
        ]) {
            expectedLinesById.put(sourceLine.Id, sourceLine);
        }
        System.assertEquals(5, expectedLinesById.size());

        Set<Id> returnedSourceLineIds = new Set<Id>();
        Set<Integer> returnedSampleLineNumbers = new Set<Integer>();
        Integer fittingLineCount = 0;
        ReturnsPrototypeController.DemoLine fiftyFittingsLine;
        ReturnsPrototypeController.DemoLine tenFittingsLine;
        Map<String, ReturnsPrototypeController.DemoLine> linesByProduct = new Map<String, ReturnsPrototypeController.DemoLine>();
        for (ReturnsPrototypeController.DemoLine line : scenario.lines) {
            returnedSourceLineIds.add(line.id);
            returnedSampleLineNumbers.add(line.sampleLineNumber);
            System.assertNotEquals(null, line.id, 'Every returned line must retain its Salesforce source record identity.');
            System.assertNotEquals(null, line.lineName, 'Every returned line must retain its source line label.');
            Pinewick_Demo_Order_Line__c expectedSourceLine = expectedLinesById.get(line.id);
            System.assertNotEquals(null, expectedSourceLine, 'Every returned Id must match one fetched source row.');
            System.assertEquals(expectedSourceLine.Name, line.lineName, 'Each returned source Id must retain the Name of that exact row.');
            String expectedDisplayProductName = expectedSourceLine.Product_Name__c == 'Fittings (second source line)'
                ? 'Fittings'
                : expectedSourceLine.Product_Name__c;
            System.assertEquals(expectedDisplayProductName, line.productName, 'Product display must remain attached to the exact source Id.');
            System.assertEquals(expectedSourceLine.Category_Code__c, line.category, 'Category must remain attached to the exact source Id.');
            System.assertEquals(expectedSourceLine.Shipped_Quantity__c, line.shippedQuantity, 'Quantity must remain attached to the exact source Id.');
            System.assertEquals(expectedSourceLine.Unit_Of_Measure__c, line.unitLabel, 'Unit must remain attached to the exact source Id.');
            System.assertEquals(
                expectedSourceLine.Ship_Date__c.daysBetween(Date.newInstance(2026, 12, 11)),
                line.daysSinceShip,
                'Ship age must remain attached to the exact source Id.'
            );
            System.assertEquals(expectedSourceLine.Hazmat__c, line.requiresDropoff, 'Hazmat handling must remain attached to the exact source Id.');
            System.assertNotEquals(null, line.sampleLineNumber, 'Every displayed source line must have a visible sample-line number.');
            System.assertNotEquals(null, line.category, 'Every approved source line must retain its category.');
            System.assertNotEquals(null, line.shippedQuantity, 'Every approved source line must retain its own shipped quantity.');
            System.assertNotEquals(null, line.unitLabel, 'Every approved source line must retain its unit.');
            System.assertNotEquals(null, line.daysSinceShip, 'Every seeded source line must have a ship-age result.');
            if (line.productName == 'Fittings') {
                fittingLineCount++;
                if (line.shippedQuantity == 50) {
                    fiftyFittingsLine = line;
                } else if (line.shippedQuantity == 10) {
                    tenFittingsLine = line;
                }
                System.assertEquals(true, line.eligible);
                System.assertEquals(null, line.ineligibleReason, 'Eligible fittings lines must not show an ineligibility reason.');
            } else {
                linesByProduct.put(line.productName, line);
            }
        }
        System.assertEquals(5, returnedSourceLineIds.size());
        System.assertEquals(5, returnedSampleLineNumbers.size());
        System.assertEquals(2, fittingLineCount);
        System.assertEquals(30, scenario.returnWindowDays);
        System.assertNotEquals(null, scenario.orderName);
        System.assertEquals(ReturnsPrototypeController.testOrderName, scenario.orderName);

        System.assertEquals('Fittings', fiftyFittingsLine.productName);
        System.assertEquals('FST', fiftyFittingsLine.category);
        System.assertEquals(50, fiftyFittingsLine.shippedQuantity);
        System.assertEquals('each', fiftyFittingsLine.unitLabel);
        System.assertEquals(12, fiftyFittingsLine.daysSinceShip);
        System.assertEquals(false, fiftyFittingsLine.requiresDropoff);
        System.assertEquals('Fittings', tenFittingsLine.productName);
        System.assertEquals('FST', tenFittingsLine.category);
        System.assertEquals(10, tenFittingsLine.shippedQuantity);
        System.assertEquals('each', tenFittingsLine.unitLabel);
        System.assertEquals(12, tenFittingsLine.daysSinceShip);
        System.assertEquals(false, tenFittingsLine.requiresDropoff);
        System.assertNotEquals(fiftyFittingsLine.id, tenFittingsLine.id);
        System.assertNotEquals(fiftyFittingsLine.sampleLineNumber, tenFittingsLine.sampleLineNumber);

        System.assertEquals('CHM', linesByProduct.get('Aerosol lubricant').category);
        System.assertEquals(4, linesByProduct.get('Aerosol lubricant').shippedQuantity);
        System.assertEquals('cases', linesByProduct.get('Aerosol lubricant').unitLabel);
        System.assertEquals(12, linesByProduct.get('Aerosol lubricant').daysSinceShip);
        System.assertEquals(true, linesByProduct.get('Aerosol lubricant').eligible);
        System.assertEquals(true, linesByProduct.get('Aerosol lubricant').requiresDropoff);
        System.assertEquals(null, linesByProduct.get('Aerosol lubricant').ineligibleReason);

        System.assertEquals('PWR', linesByProduct.get('Cordless drill').category);
        System.assertEquals(1, linesByProduct.get('Cordless drill').shippedQuantity);
        System.assertEquals('each', linesByProduct.get('Cordless drill').unitLabel);
        System.assertEquals(40, linesByProduct.get('Cordless drill').daysSinceShip);
        System.assertEquals(false, linesByProduct.get('Cordless drill').requiresDropoff);
        System.assertEquals(false, linesByProduct.get('Cordless drill').eligible);
        System.assertEquals(Label.ReturnPrototype_OutsideWindow.replace('{0}', '30'), linesByProduct.get('Cordless drill').ineligibleReason);

        System.assertEquals('CTL', linesByProduct.get('Cut-to-length hose').category);
        System.assertEquals(30, linesByProduct.get('Cut-to-length hose').shippedQuantity);
        System.assertEquals('ft', linesByProduct.get('Cut-to-length hose').unitLabel);
        System.assertEquals(12, linesByProduct.get('Cut-to-length hose').daysSinceShip);
        System.assertEquals(false, linesByProduct.get('Cut-to-length hose').requiresDropoff);
        System.assertEquals(false, linesByProduct.get('Cut-to-length hose').eligible);
        System.assertEquals(Label.ReturnPrototype_NonreturnableReason, linesByProduct.get('Cut-to-length hose').ineligibleReason);
    }

    @IsTest
    static void rejectsLinesOutsideTheApprovedFiveLineScenario() {
        Pinewick_Demo_Order__c demoOrder = [SELECT Id FROM Pinewick_Demo_Order__c LIMIT 1];
        ReturnsPrototypeController.DemoScenario baseline = loadFixtureScenario();
        System.assertEquals(5, baseline.lines.size(), 'The test fixture must load successfully before adding a line.');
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
    static void rejectsDuplicateApprovedLineSignature() {
        ReturnsPrototypeController.DemoScenario baseline = loadFixtureScenario();
        System.assertEquals(5, baseline.lines.size(), 'The initial fixture must be valid before testing duplicate signatures.');
        Pinewick_Demo_Order_Line__c drillLine = [
            SELECT Id FROM Pinewick_Demo_Order_Line__c WHERE Product_Name__c = 'Cordless drill' LIMIT 1
        ];
        Pinewick_Demo_Order__c demoOrder = [SELECT Id FROM Pinewick_Demo_Order__c LIMIT 1];
        delete drillLine;
        insert new Pinewick_Demo_Order_Line__c(
            Demo_Order__c = demoOrder.Id,
            Product_Name__c = 'Fittings',
            Category_Code__c = 'FST',
            Shipped_Quantity__c = 50,
            Unit_Of_Measure__c = 'each',
            Ship_Date__c = Date.newInstance(2026, 12, 11).addDays(-12),
            Hazmat__c = false
        );
        System.assertEquals(5, [SELECT COUNT() FROM Pinewick_Demo_Order_Line__c WHERE Demo_Order__c = :demoOrder.Id]);

        Boolean rejected = false;
        try {
            loadFixtureScenario();
        } catch (AuraHandledException error) {
            rejected = true;
        }
        System.assertEquals(true, rejected, 'A duplicate approved signature cannot stand in for a different expected source line.');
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
        System.assertEquals(true, rejected, 'The loader must reject more than one Brightline order.');
    }

    @IsTest
    static void normalizesSeededAliasWithoutChangingSourceIdentity() {
        Pinewick_Demo_Order_Line__c secondFittingsLine = getFittingsLine(10);
        secondFittingsLine.Product_Name__c = 'Fittings (second source line)';
        update secondFittingsLine;

        ReturnsPrototypeController.DemoScenario scenario = loadFixtureScenario();
        ReturnsPrototypeController.DemoLine returnedSecondLine;
        Integer fittingLineCount = 0;
        for (ReturnsPrototypeController.DemoLine line : scenario.lines) {
            if (line.productName == 'Fittings') {
                fittingLineCount++;
            }
            if (line.id == secondFittingsLine.Id) {
                returnedSecondLine = line;
            }
        }
        System.assertEquals(2, fittingLineCount);
        System.assertEquals(secondFittingsLine.Id, returnedSecondLine.id);
        System.assertEquals(secondFittingsLine.Name, returnedSecondLine.lineName);
        System.assertEquals('Fittings', returnedSecondLine.productName);
        System.assertEquals('FST', returnedSecondLine.category);
        System.assertEquals(10, returnedSecondLine.shippedQuantity);
        System.assertEquals('each', returnedSecondLine.unitLabel);
    }

    @IsTest
    static void acceptsReplacementLineByApprovedAttributes() {
        Pinewick_Demo_Order_Line__c oldLine = getFittingsLine(10);
        Id oldLineId = oldLine.Id;
        delete oldLine;
        Pinewick_Demo_Order__c demoOrder = [SELECT Id FROM Pinewick_Demo_Order__c LIMIT 1];
        Pinewick_Demo_Order_Line__c replacementLine = new Pinewick_Demo_Order_Line__c(
            Demo_Order__c = demoOrder.Id,
            Product_Name__c = 'Fittings',
            Category_Code__c = 'FST',
            Shipped_Quantity__c = 10,
            Unit_Of_Measure__c = 'each',
            Ship_Date__c = Date.newInstance(2026, 12, 11).addDays(-12),
            Hazmat__c = false
        );
        insert replacementLine;

        ReturnsPrototypeController.DemoScenario scenario = loadFixtureScenario();
        ReturnsPrototypeController.DemoLine tenFittingsLine;
        ReturnsPrototypeController.DemoLine fiftyFittingsLine;
        Integer fittingLineCount = 0;
        for (ReturnsPrototypeController.DemoLine line : scenario.lines) {
            if (line.productName == 'Fittings') {
                fittingLineCount++;
                if (line.shippedQuantity == 10) {
                    tenFittingsLine = line;
                } else if (line.shippedQuantity == 50) {
                    fiftyFittingsLine = line;
                }
            }
        }
        System.assertEquals(2, fittingLineCount);
        System.assertEquals(10, tenFittingsLine.shippedQuantity);
        System.assertEquals(50, fiftyFittingsLine.shippedQuantity);
        System.assertEquals(replacementLine.Id, tenFittingsLine.id);
        System.assertNotEquals(oldLineId, tenFittingsLine.id);
        System.assertNotEquals(tenFittingsLine.id, fiftyFittingsLine.id);
    }

    @IsTest
    static void rejectsAChangedApprovedLineEvenWhenProductIsTheSame() {
        Pinewick_Demo_Order_Line__c secondFittingsLine = getFittingsLine(10);
        secondFittingsLine.Shipped_Quantity__c = 11;
        update secondFittingsLine;

        Boolean rejected = false;
        try {
            loadFixtureScenario();
        } catch (AuraHandledException error) {
            rejected = true;
        }
        System.assertEquals(true, rejected, 'The loader must reject a line whose approved source quantity changed.');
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
}
